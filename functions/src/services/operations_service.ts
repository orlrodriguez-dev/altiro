import { assertRestaurantRole, CallerContext } from '../auth/roles';
import { DomainError } from '../errors';
import { Clock, DataStore } from '../store/data_store';
import {
  CapacitySlotDoc,
  KdsTicketDoc,
  OrderDoc,
  OrderStatus,
  RestaurantDoc,
} from '../types';
import { releaseOrderResourcesInTx } from './orders_service';

const LINEAR_KDS_FLOW: OrderStatus[] = [
  'confirmed',
  'preparing',
  'ready',
  'delivered',
];

export interface AdvanceKdsTicketInput {
  orderId: string;
  nextStatus: 'preparing' | 'ready' | 'delivered';
  expectedVersion?: number;
}

export interface AdvanceKdsTicketResult {
  orderId: string;
  status: OrderStatus;
  version: number;
}

/**
 * Avanza la comanda en cocina (Recibido/confirmed -> En preparación -> Listo -> Entregado)
 * sincronizando atómicamente `orders/{orderId}` y `kds_tickets/{orderId}`.
 */
export async function advanceKdsTicketStatus(
  store: DataStore,
  caller: CallerContext,
  input: AdvanceKdsTicketInput,
  clock: Clock = () => Date.now(),
): Promise<AdvanceKdsTicketResult> {
  const preOrder = await store.get<OrderDoc>(`orders/${input.orderId}`);
  if (!preOrder) {
    throw new DomainError('NOT_FOUND', 'Comanda u orden no encontrada.');
  }
  // Aislamiento estricto: rol kitchen activo en el restaurante dueño del pedido.
  await assertRestaurantRole(store, preOrder.restaurantId, caller.uid, 'kitchen');

  const now = clock();

  return store.runTransaction(async (tx) => {
    const orderPath = `orders/${input.orderId}`;
    const ticketPath = `kds_tickets/${input.orderId}`;

    const order = await tx.get<OrderDoc>(orderPath);
    if (!order) {
      throw new DomainError('NOT_FOUND', 'Orden no encontrada.');
    }
    if (order.paymentStatus !== 'confirmed') {
      throw new DomainError(
        'FORBIDDEN',
        'No se puede operar en KDS una orden sin pago confirmado.',
      );
    }
    if (
      input.expectedVersion !== undefined &&
      order.version !== input.expectedVersion
    ) {
      throw new DomainError(
        'VERSION_CONFLICT',
        'La comanda fue modificada concurrentemente. Actualiza la vista.',
      );
    }

    const currentIdx = LINEAR_KDS_FLOW.indexOf(order.status);
    const nextIdx = LINEAR_KDS_FLOW.indexOf(input.nextStatus);
    if (currentIdx < 0 || nextIdx !== currentIdx + 1) {
      throw new DomainError(
        'INVALID_TRANSITION',
        `Transición no permitida: ${order.status} -> ${input.nextStatus}.`,
      );
    }

    const nextVersion = order.version + 1;
    const orderPatch: Record<string, unknown> = {
      status: input.nextStatus,
      version: nextVersion,
      updatedAtMs: now,
    };
    if (input.nextStatus === 'preparing') {
      orderPatch.prepStartedAtMs = now;
    } else if (input.nextStatus === 'delivered') {
      orderPatch.closedAtMs = now;
    }

    tx.update(orderPath, orderPatch);

    const ticket = await tx.get<KdsTicketDoc>(ticketPath);
    if (ticket) {
      tx.update(ticketPath, {
        state: input.nextStatus,
        version: nextVersion,
        updatedAtMs: now,
      });
    }

    return {
      orderId: input.orderId,
      status: input.nextStatus,
      version: nextVersion,
    };
  });
}

export type ArrivalAction =
  | 'check_in'
  | 'late_notice'
  | 'close_no_show'
  | 'deliver';

export interface RegisterArrivalInput {
  orderId: string;
  action: ArrivalAction;
  reason?: string;
}

export interface RegisterArrivalResult {
  orderId: string;
  action: ArrivalAction;
  status: OrderStatus;
  arrived: boolean;
  minutesLate: number;
}

/**
 * Reglas RN-03, RN-07 y TC-18:
 * - check_in: registra llegada del comensal.
 * - late_notice: aviso/contacto desde +15 min de atraso sin llegada.
 * - close_no_show: bloqueado antes de +20 min; permitido desde +20 min con motivo y registro auditable.
 * - deliver: marca pedido entregado desde Partners sincronizando `kds_tickets`.
 */
export async function registerArrivalAndDelivery(
  store: DataStore,
  caller: CallerContext,
  input: RegisterArrivalInput,
  clock: Clock = () => Date.now(),
): Promise<RegisterArrivalResult> {
  const preOrder = await store.get<OrderDoc>(`orders/${input.orderId}`);
  if (!preOrder) {
    throw new DomainError('NOT_FOUND', 'Reserva no encontrada.');
  }
  await assertRestaurantRole(store, preOrder.restaurantId, caller.uid, 'admin');

  const now = clock();

  return store.runTransaction(async (tx) => {
    const orderPath = `orders/${input.orderId}`;
    const ticketPath = `kds_tickets/${input.orderId}`;
    const order = await tx.get<OrderDoc>(orderPath);
    if (!order) {
      throw new DomainError('NOT_FOUND', 'Reserva no encontrada.');
    }

    const minutesLate = Math.floor((now - order.arrivalAtMs) / (60 * 1000));
    const nextVersion = order.version + 1;

    if (input.action === 'check_in') {
      tx.update(orderPath, {
        arrived: true,
        arrivedAtMs: now,
        version: nextVersion,
        updatedAtMs: now,
      });
      return {
        orderId: input.orderId,
        action: input.action,
        status: order.status,
        arrived: true,
        minutesLate,
      };
    }

    if (input.action === 'late_notice') {
      if (order.arrived) {
        throw new DomainError(
          'INVALID_TRANSITION',
          'El comensal ya registró su llegada.',
        );
      }
      if (minutesLate < 15) {
        throw new DomainError(
          'TOO_EARLY_FOR_NO_SHOW',
          'El aviso de atraso aplica a partir de +15 minutos desde la hora acordada.',
        );
      }
      tx.update(orderPath, {
        lateNoticeSentAtMs: now,
        version: nextVersion,
        updatedAtMs: now,
      });
      tx.set(`audit_events/late_${input.orderId}_${now}`, {
        rid: order.restaurantId,
        actorUid: caller.uid,
        entity: 'order',
        entityId: input.orderId,
        action: 'late_notice_sent',
        minutesLate,
        tsMs: now,
      });
      return {
        orderId: input.orderId,
        action: input.action,
        status: order.status,
        arrived: false,
        minutesLate,
      };
    }

    if (input.action === 'close_no_show') {
      if (order.arrived) {
        throw new DomainError(
          'INVALID_TRANSITION',
          'No se puede cerrar por inasistencia si el comensal ya llegó.',
        );
      }
      if (minutesLate < 20) {
        throw new DomainError(
          'TOO_EARLY_FOR_NO_SHOW',
          `El cierre por inasistencia solo se permite desde +20 min (actual: +${Math.max(0, minutesLate)} min).`,
        );
      }
      const reason = input.reason?.trim();
      if (!reason || reason.length < 4) {
        throw new DomainError(
          'INVALID_ARGUMENT',
          'Debes registrar un motivo y constancia de contacto para cerrar por inasistencia.',
        );
      }

      const restPath = `restaurants/${order.restaurantId}`;
      const slotPath = `capacity_slots/${order.slotId}`;
      const restaurant = await tx.get<RestaurantDoc>(restPath);
      const slot = await tx.get<CapacitySlotDoc>(slotPath);

      // Libera mesa/cupo pero NO devuelve stock si ya se empezó a preparar.
      if (!order.resourcesReleased && restaurant) {
        releaseOrderResourcesInTx({
          tx,
          restPath,
          restaurant,
          slotPath,
          slot,
          order,
          fromCommitted: order.paymentStatus === 'confirmed',
          now,
          restoreStock: false,
        });
      }

      tx.update(orderPath, {
        status: 'closed_no_show',
        resourcesReleased: true,
        closedAtMs: now,
        closeReason: reason,
        version: nextVersion,
        updatedAtMs: now,
      });
      const ticket = await tx.get<KdsTicketDoc>(ticketPath);
      if (ticket) {
        tx.update(ticketPath, {
          state: 'closed_no_show',
          version: nextVersion,
          updatedAtMs: now,
        });
      }
      tx.set(`audit_events/noshow_${input.orderId}_${now}`, {
        rid: order.restaurantId,
        actorUid: caller.uid,
        entity: 'order',
        entityId: input.orderId,
        action: 'closed_no_show',
        reason,
        minutesLate,
        tsMs: now,
      });

      return {
        orderId: input.orderId,
        action: input.action,
        status: 'closed_no_show',
        arrived: false,
        minutesLate,
      };
    }

    // deliver
    tx.update(orderPath, {
      status: 'delivered',
      closedAtMs: now,
      version: nextVersion,
      updatedAtMs: now,
    });
    const ticket = await tx.get<KdsTicketDoc>(ticketPath);
    if (ticket) {
      tx.update(ticketPath, {
        state: 'delivered',
        version: nextVersion,
        updatedAtMs: now,
      });
    }
    return {
      orderId: input.orderId,
      action: input.action,
      status: 'delivered',
      arrived: order.arrived,
      minutesLate,
    };
  });
}
