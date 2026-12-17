import * as crypto from 'crypto';
import { assertOrderOwner, CallerContext } from '../auth/roles';
import { DomainError } from '../errors';
import { Clock, DataStore } from '../store/data_store';
import {
  CapacitySlotDoc,
  KdsTicketDoc,
  OrderDoc,
  OrderItemDoc,
  OrderItemInput,
  PaymentDoc,
  ReservationModality,
  RestaurantDoc,
} from '../types';
import {
  buildAlternativeTimes,
  buildSlotId,
  computeNeededTables,
  computeStartTarget,
  DEFAULT_PREP_MINUTES,
  evaluateWindowCapacity,
  HOLD_TTL_MS,
  parseArrivalEpochMs,
  parseTimeToMinutes,
  snapToWindowStart,
  validateDateIso,
} from './capacity_engine';
import { validateCouponInternal } from './premium_service';
import { WebpayAdapter } from './webpay_adapter';

export interface CreateOrderHoldInput {
  restaurantId: string;
  reservationDateIso: string; // YYYY-MM-DD
  arrivalTime: string; // HH:MM
  modality: ReservationModality;
  partySize: number;
  guestNames: string[];
  items: OrderItemInput[];
  authorName?: string;
  couponCode?: string;
  requestId?: string;
}

export interface CreateOrderHoldResult {
  orderId: string;
  orderCode: string;
  subtotalClp: number;
  discountClp: number;
  totalClp: number;
  holdExpiresAtMs: number;
  startTargetTime: string;
  slotId: string;
}

export async function createOrderHold(
  store: DataStore,
  caller: CallerContext,
  input: CreateOrderHoldInput,
  clock: Clock = () => Date.now(),
): Promise<CreateOrderHoldResult> {
  if (!input.restaurantId?.trim()) {
    throw new DomainError('INVALID_ARGUMENT', 'restaurantId es obligatorio.');
  }
  if (!Array.isArray(input.items) || input.items.length === 0) {
    throw new DomainError(
      'INVALID_ARGUMENT',
      'Debes incluir al menos un producto en el pedido.',
    );
  }
  if (input.modality !== 'dineIn' && input.modality !== 'pickup') {
    throw new DomainError('INVALID_ARGUMENT', 'Modalidad inválida.');
  }
  const partySize = Math.floor(Number(input.partySize || 1));
  if (partySize < 1 || partySize > 8) {
    throw new DomainError(
      'INVALID_ARGUMENT',
      'La cantidad de personas debe estar entre 1 y 8.',
    );
  }

  const dateIso = validateDateIso(input.reservationDateIso);
  const arrivalMinutes = parseTimeToMinutes(input.arrivalTime);
  const arrivalAtMs = parseArrivalEpochMs(dateIso, input.arrivalTime);
  const windowStartMin = snapToWindowStart(arrivalMinutes);
  const slotId = buildSlotId(input.restaurantId, dateIso, windowStartMin);
  const neededTables = computeNeededTables(input.modality, partySize);
  const now = clock();

  // Idempotencia opcional por requestId
  if (input.requestId) {
    const existing = await store.query<OrderDoc>('orders', [
      { field: 'uid', op: '==', value: caller.uid },
    ]);
    const match = existing.find(
      (d) =>
        (d.data as unknown as Record<string, unknown>).requestId ===
        input.requestId,
    );
    if (match) {
      return {
        orderId: match.id,
        orderCode: match.data.orderCode,
        subtotalClp: match.data.subtotalClp,
        discountClp: match.data.discountClp,
        totalClp: match.data.totalClp,
        holdExpiresAtMs: match.data.holdExpiresAtMs,
        startTargetTime: match.data.startTargetTime,
        slotId: match.data.slotId,
      };
    }
  }

  // Transacción atómica Firestore: lee restaurante + slot + cupón ANTES de escribir.
  return store.runTransaction(async (tx) => {
    const restPath = `restaurants/${input.restaurantId}`;
    const slotPath = `capacity_slots/${slotId}`;

    const restaurant = await tx.get<RestaurantDoc>(restPath);
    if (!restaurant || !restaurant.approved) {
      throw new DomainError(
        'NOT_FOUND',
        'El restaurante no existe o no está habilitado.',
      );
    }
    if (!restaurant.available) {
      throw new DomainError(
        'CAPACITY_UNAVAILABLE',
        'El restaurante pausó temporalmente la recepción de nuevos pedidos.',
      );
    }

    const slot = await tx.get<CapacitySlotDoc>(slotPath);

    // 1. Validar ítems contra catálogo del servidor (precios y stock reales).
    const updatedProducts = restaurant.products.map((p) => ({ ...p }));
    const resolvedItems: OrderItemDoc[] = [];
    let subtotalClp = 0;
    let kitchenLoadUnits = 0;
    let maxPrepMin = DEFAULT_PREP_MINUTES;

    for (const rawItem of input.items) {
      const qty = Math.floor(Number(rawItem.quantity));
      if (qty <= 0 || qty > 50) {
        throw new DomainError('INVALID_ARGUMENT', 'Cantidad inválida en ítem.');
      }
      const product = updatedProducts.find((p) => p.id === rawItem.productId);
      if (!product || product.available === false) {
        throw new DomainError(
          'STOCK_UNAVAILABLE',
          `El producto ${rawItem.productId} no está disponible.`,
        );
      }
      if (typeof product.stock === 'number' && product.stock < qty) {
        throw new DomainError(
          'STOCK_UNAVAILABLE',
          `Stock insuficiente para ${product.name} (disponible: ${product.stock}).`,
        );
      }
      if (typeof product.stock === 'number') {
        product.stock -= qty;
      }
      subtotalClp += product.priceClp * qty;
      kitchenLoadUnits += qty;
      maxPrepMin = Math.max(maxPrepMin, product.prepMin ?? DEFAULT_PREP_MINUTES);

      resolvedItems.push({
        productId: product.id,
        name: product.name,
        priceClp: product.priceClp,
        personIndex: Math.max(0, Math.min(partySize - 1, rawItem.personIndex)),
        quantity: qty,
        note: (rawItem.note ?? '').trim().slice(0, 140),
      });
    }

    // 2. Validar capacidad mixta (mesas protegidas vs carga convencional + cocina).
    const cap = evaluateWindowCapacity({
      restaurant,
      slot,
      neededTables,
      kitchenLoadUnits,
    });
    if (!cap.ok) {
      throw new DomainError(
        'CAPACITY_UNAVAILABLE',
        cap.reason ?? 'Sin cupo disponible en el horario elegido.',
        {
          alternatives: buildAlternativeTimes(windowStartMin, 3),
        },
      );
    }

    // 3. Validar cupón opcional en servidor (atómico si aplica).
    let discountClp = 0;
    let normalizedCoupon: string | undefined;
    if (input.couponCode && input.couponCode.trim().length > 0) {
      const couponCheck = await validateCouponInternal({
        tx,
        rid: input.restaurantId,
        uid: caller.uid,
        code: input.couponCode,
        subtotalClp,
        restaurant,
        now,
      });
      discountClp = couponCheck.discountClp;
      normalizedCoupon = couponCheck.code;

      tx.update(`coupons/${couponCheck.couponId}`, {
        usedCount: couponCheck.nextUsedCount,
      });
      tx.set(`redemptions/${couponCheck.couponId}_${caller.uid}`, {
        couponId: couponCheck.couponId,
        rid: input.restaurantId,
        uid: caller.uid,
        code: normalizedCoupon,
        redeemedAtMs: now,
      });
    }

    const totalClp = Math.max(0, subtotalClp - discountClp);
    const commissionClp = Math.round(totalClp * 0.06);
    const estimatedPspFeeClp = Math.round(totalClp * 0.025);
    const expectedNetClp = Math.max(
      0,
      totalClp - commissionClp - estimatedPspFeeClp,
    );

    const { startTargetTime, startTargetMinutes } = computeStartTarget(
      arrivalMinutes,
      maxPrepMin,
    );
    const startTargetAtMs =
      arrivalAtMs - (arrivalMinutes - startTargetMinutes) * 60 * 1000;

    const orderId = `ALT-${crypto.randomBytes(3).toString('hex').toUpperCase()}`;
    const orderCode = `#${orderId}`;
    const holdExpiresAtMs = now + HOLD_TTL_MS;

    const guestNames = Array.from({ length: partySize }, (_, idx) => {
      const raw = input.guestNames?.[idx]?.trim();
      return raw && raw.length > 0 ? raw : `Persona ${idx + 1}`;
    });

    const nextSlot: CapacitySlotDoc = {
      rid: input.restaurantId,
      slotDate: dateIso,
      windowStartMin,
      heldTables: (slot?.heldTables ?? 0) + neededTables,
      committedTables: slot?.committedTables ?? 0,
      heldKitchenLoad: (slot?.heldKitchenLoad ?? 0) + kitchenLoadUnits,
      committedKitchenLoad: slot?.committedKitchenLoad ?? 0,
      updatedAtMs: now,
    };

    const orderDoc: OrderDoc & { requestId?: string } = {
      uid: caller.uid,
      orderCode,
      restaurantId: input.restaurantId,
      restaurantName: restaurant.name,
      restaurantEmoji: restaurant.emoji || '🍽️',
      reservationDateIso: dateIso,
      arrivalTime: input.arrivalTime.trim(),
      arrivalAtMs,
      startTargetTime,
      startTargetAtMs,
      slotId,
      neededTables,
      kitchenLoadUnits,
      modality: input.modality,
      partySize,
      guestNames,
      items: resolvedItems,
      subtotalClp,
      discountClp,
      totalClp,
      commissionClp,
      estimatedPspFeeClp,
      expectedNetClp,
      ...(normalizedCoupon ? { couponCode: normalizedCoupon } : {}),
      status: 'pending_payment',
      paymentStatus: 'pending',
      holdExpiresAtMs,
      resourcesReleased: false,
      arrived: false,
      authorName: (input.authorName ?? '').trim() || guestNames[0],
      reviewed: false,
      version: 1,
      createdAtMs: now,
      updatedAtMs: now,
      ...(input.requestId ? { requestId: input.requestId } : {}),
    };

    // Escrituras atómicas (sin crear kds_tickets hasta que el pago sea confirmado)
    tx.update(restPath, { products: updatedProducts, updatedAtMs: now });
    tx.set(slotPath, nextSlot as unknown as Record<string, unknown>);
    tx.set(`orders/${orderId}`, orderDoc as unknown as Record<string, unknown>);

    return {
      orderId,
      orderCode,
      subtotalClp,
      discountClp,
      totalClp,
      holdExpiresAtMs,
      startTargetTime,
      slotId,
    };
  });
}

export interface InitWebpayPaymentInput {
  orderId: string;
  returnUrl: string;
  requestId?: string;
}

export interface InitWebpayPaymentResult {
  orderId: string;
  token: string;
  checkoutUrl: string;
  amountClp: number;
}

/**
 * Inicia transacción en Webpay Plus FUERA de la transacción Firestore.
 * Idempotente por orderId/requestId.
 */
export async function initWebpayPayment(
  store: DataStore,
  webpay: WebpayAdapter,
  caller: CallerContext,
  input: InitWebpayPaymentInput,
  clock: Clock = () => Date.now(),
): Promise<InitWebpayPaymentResult> {
  const order = await store.get<OrderDoc>(`orders/${input.orderId}`);
  if (!order) {
    throw new DomainError('NOT_FOUND', 'Orden no encontrada.');
  }
  assertOrderOwner(order.uid, caller.uid);

  const now = clock();
  if (order.paymentStatus === 'confirmed') {
    throw new DomainError('INVALID_TRANSITION', 'La orden ya está pagada.');
  }
  if (order.status !== 'pending_payment') {
    throw new DomainError(
      'INVALID_TRANSITION',
      `La orden no admite pago en estado ${order.status}.`,
    );
  }
  if (now >= order.holdExpiresAtMs) {
    throw new DomainError(
      'HOLD_EXPIRED',
      'El cupo temporal expiró. Vuelve a confirmar disponibilidad.',
    );
  }

  // Idempotencia: si ya existe un pago pendiente para esta orden, reutilizarlo.
  const idempotencyKey = input.requestId || `pay_${input.orderId}`;
  const existingPayment = await store.get<PaymentDoc>(
    `payments/${idempotencyKey}`,
  );
  if (existingPayment && existingPayment.status === 'PENDING') {
    return {
      orderId: input.orderId,
      token: existingPayment.token,
      checkoutUrl: existingPayment.checkoutUrl,
      amountClp: existingPayment.amountClp,
    };
  }

  // Llamada externa a Webpay FUERA de cualquier transacción Firestore.
  const created = await webpay.createTransaction({
    buyOrder: input.orderId,
    sessionId: `${caller.uid}_${input.orderId}`,
    amountClp: order.totalClp,
    returnUrl: input.returnUrl,
  });

  const paymentDoc: PaymentDoc = {
    orderId: input.orderId,
    purpose: 'ORDER',
    provider: 'WEBPAY_PLUS',
    amountClp: order.totalClp,
    token: created.token,
    checkoutUrl: created.checkoutUrl,
    status: 'PENDING',
    idempotencyKey,
    createdAtMs: now,
    updatedAtMs: now,
  };

  await store.set(
    `payments/${idempotencyKey}`,
    paymentDoc as unknown as Record<string, unknown>,
  );
  await store.update(`orders/${input.orderId}`, {
    paymentToken: created.token,
    updatedAtMs: now,
  });

  return {
    orderId: input.orderId,
    token: created.token,
    checkoutUrl: created.checkoutUrl,
    amountClp: order.totalClp,
  };
}

export interface ConfirmWebpayPaymentInput {
  orderId: string;
  token: string;
  requestId?: string;
}

export interface ConfirmWebpayPaymentResult {
  orderId: string;
  paymentStatus: OrderDoc['paymentStatus'];
  orderStatus: OrderDoc['status'];
  kdsTicketCreated: boolean;
  idempotentReplay: boolean;
}

/**
 * Confirma el retorno Webpay mediante commit/status FUERA de Firestore y luego
 * aplica transición atómica e idempotente en Firestore.
 * Regla estricta: SIN AUTHORIZED + monto exacto NUNCA se crea `kds_tickets`.
 */
export async function confirmWebpayPayment(
  store: DataStore,
  webpay: WebpayAdapter,
  caller: CallerContext,
  input: ConfirmWebpayPaymentInput,
  clock: Clock = () => Date.now(),
): Promise<ConfirmWebpayPaymentResult> {
  const preOrder = await store.get<OrderDoc>(`orders/${input.orderId}`);
  if (!preOrder) {
    throw new DomainError('NOT_FOUND', 'Orden no encontrada.');
  }
  assertOrderOwner(preOrder.uid, caller.uid);

  // Idempotencia rápida si ya fue confirmada previamente.
  if (preOrder.paymentStatus === 'confirmed') {
    return {
      orderId: input.orderId,
      paymentStatus: 'confirmed',
      orderStatus: preOrder.status,
      kdsTicketCreated: true,
      idempotentReplay: true,
    };
  }

  // 1. Consultar/confirmar en PSP FUERA de la transacción de Firestore.
  const pspResult = await webpay.commitTransaction(input.token);
  const now = clock();

  // 2. Conciliar y persistir atómicamente en Firestore.
  return store.runTransaction(async (tx) => {
    const orderPath = `orders/${input.orderId}`;
    const order = await tx.get<OrderDoc>(orderPath);
    if (!order) {
      throw new DomainError('NOT_FOUND', 'Orden no encontrada.');
    }

    // Re-verificación idempotente dentro de la transacción.
    if (order.paymentStatus === 'confirmed') {
      return {
        orderId: input.orderId,
        paymentStatus: 'confirmed',
        orderStatus: order.status,
        kdsTicketCreated: true,
        idempotentReplay: true,
      };
    }

    const restPath = `restaurants/${order.restaurantId}`;
    const slotPath = `capacity_slots/${order.slotId}`;
    const paymentKey = input.requestId || `pay_${input.orderId}`;

    const restaurant = await tx.get<RestaurantDoc>(restPath);
    const slot = await tx.get<CapacitySlotDoc>(slotPath);

    const amountMatches = pspResult.amountClp === order.totalClp;
    const isAuthorized =
      pspResult.status === 'AUTHORIZED' &&
      pspResult.responseCode === 0 &&
      amountMatches;

    // Caso A: Pago incierto (timeout/red/mismatch) -> NO crea KDS, NO libera cupo todavía.
    if (pspResult.status === 'UNCERTAIN' || (pspResult.status === 'AUTHORIZED' && !amountMatches)) {
      tx.update(orderPath, {
        paymentStatus: 'uncertain',
        version: order.version + 1,
        updatedAtMs: now,
      });
      tx.set(
        `payments/${paymentKey}`,
        {
          orderId: input.orderId,
          purpose: 'ORDER',
          provider: 'WEBPAY_PLUS',
          token: input.token,
          amountClp: order.totalClp,
          status: 'UNCERTAIN',
          responseCode: pspResult.responseCode,
          updatedAtMs: now,
        },
        true,
      );
      return {
        orderId: input.orderId,
        paymentStatus: 'uncertain',
        orderStatus: order.status,
        kdsTicketCreated: false,
        idempotentReplay: false,
      };
    }

    // Caso B: Pago rechazado -> liberar hold y stock una sola vez, NUNCA crear KDS.
    if (!isAuthorized) {
      if (!order.resourcesReleased && restaurant) {
        releaseOrderResourcesInTx({
          tx,
          restPath,
          restaurant,
          slotPath,
          slot,
          order,
          fromCommitted: false,
          now,
        });
      }
      tx.update(orderPath, {
        status: 'cancelled',
        paymentStatus: 'rejected',
        resourcesReleased: true,
        closedAtMs: now,
        closeReason: 'payment_rejected',
        version: order.version + 1,
        updatedAtMs: now,
      });
      tx.set(
        `payments/${paymentKey}`,
        {
          orderId: input.orderId,
          purpose: 'ORDER',
          provider: 'WEBPAY_PLUS',
          token: input.token,
          amountClp: order.totalClp,
          status: 'REJECTED',
          responseCode: pspResult.responseCode,
          updatedAtMs: now,
        },
        true,
      );
      return {
        orderId: input.orderId,
        paymentStatus: 'rejected',
        orderStatus: 'cancelled',
        kdsTicketCreated: false,
        idempotentReplay: false,
      };
    }

    // Caso C: Pago autorizado tardío cuando el hold ya expiró y se liberaron recursos.
    if (order.resourcesReleased || order.paymentStatus === 'expired') {
      // No sobrevender: registrar incidente para devolución/revisión.
      tx.update(orderPath, {
        status: 'refund_review',
        paymentStatus: 'uncertain',
        closeReason: 'late_payment_after_hold_expired',
        version: order.version + 1,
        updatedAtMs: now,
      });
      tx.set(`support_cases/late_${input.orderId}`, {
        orderId: input.orderId,
        rid: order.restaurantId,
        uid: order.uid,
        reason: 'Pago tardío recibido tras vencimiento del hold; requiere devolución.',
        status: 'OPEN',
        createdAtMs: now,
      });
      return {
        orderId: input.orderId,
        paymentStatus: 'uncertain',
        orderStatus: 'refund_review',
        kdsTicketCreated: false,
        idempotentReplay: false,
      };
    }

    // Caso D: Pago autorizado dentro de hold -> pasar held -> committed y crear kds_tickets/{orderId}.
    if (slot) {
      tx.update(slotPath, {
        heldTables: Math.max(0, slot.heldTables - order.neededTables),
        committedTables: slot.committedTables + order.neededTables,
        heldKitchenLoad: Math.max(0, slot.heldKitchenLoad - order.kitchenLoadUnits),
        committedKitchenLoad: slot.committedKitchenLoad + order.kitchenLoadUnits,
        updatedAtMs: now,
      });
    }

    const nextVersion = order.version + 1;
    tx.update(orderPath, {
      status: 'confirmed',
      paymentStatus: 'confirmed',
      paymentToken: input.token,
      version: nextVersion,
      updatedAtMs: now,
    });

    tx.set(
      `payments/${paymentKey}`,
      {
        orderId: input.orderId,
        purpose: 'ORDER',
        provider: 'WEBPAY_PLUS',
        token: input.token,
        amountClp: order.totalClp,
        status: 'AUTHORIZED',
        responseCode: 0,
        updatedAtMs: now,
      },
      true,
    );

    // Proyección mínima de comanda para cocina (sin precios ni contacto del cliente).
    const kdsTicket: KdsTicketDoc = {
      rid: order.restaurantId,
      orderId: input.orderId,
      orderCode: order.orderCode,
      arrivalTime: order.arrivalTime,
      startTargetTime: order.startTargetTime,
      startTargetAtMs: order.startTargetAtMs,
      modality: order.modality,
      partySize: order.partySize,
      guestNames: order.guestNames,
      items: order.items.map((i) => ({
        name: i.name,
        quantity: i.quantity,
        personIndex: i.personIndex,
        note: i.note,
      })),
      state: 'confirmed',
      version: nextVersion,
      updatedAtMs: now,
    };
    tx.set(
      `kds_tickets/${input.orderId}`,
      kdsTicket as unknown as Record<string, unknown>,
    );

    return {
      orderId: input.orderId,
      paymentStatus: 'confirmed',
      orderStatus: 'confirmed',
      kdsTicketCreated: true,
      idempotentReplay: false,
    };
  });
}

/**
 * Libera holds vencidos sin pago confirmado (nunca libera pagos 'uncertain').
 */
export async function expireStaleHolds(
  store: DataStore,
  clock: Clock = () => Date.now(),
): Promise<{ expiredCount: number; expiredOrderIds: string[] }> {
  const now = clock();
  const candidates = await store.query<OrderDoc>('orders', [
    { field: 'paymentStatus', op: '==', value: 'pending' },
    { field: 'holdExpiresAtMs', op: '<=', value: now },
  ]);

  const expiredOrderIds: string[] = [];

  for (const item of candidates) {
    const expired = await store.runTransaction(async (tx) => {
      const orderPath = `orders/${item.id}`;
      const order = await tx.get<OrderDoc>(orderPath);
      if (
        !order ||
        order.paymentStatus !== 'pending' ||
        order.holdExpiresAtMs > now ||
        order.resourcesReleased
      ) {
        return false;
      }

      const restPath = `restaurants/${order.restaurantId}`;
      const slotPath = `capacity_slots/${order.slotId}`;
      const restaurant = await tx.get<RestaurantDoc>(restPath);
      const slot = await tx.get<CapacitySlotDoc>(slotPath);

      if (restaurant) {
        releaseOrderResourcesInTx({
          tx,
          restPath,
          restaurant,
          slotPath,
          slot,
          order,
          fromCommitted: false,
          now,
        });
      }

      tx.update(orderPath, {
        status: 'cancelled',
        paymentStatus: 'expired',
        resourcesReleased: true,
        closedAtMs: now,
        closeReason: 'hold_expired',
        version: order.version + 1,
        updatedAtMs: now,
      });
      return true;
    });

    if (expired) {
      expiredOrderIds.push(item.id);
    }
  }

  return { expiredCount: expiredOrderIds.length, expiredOrderIds };
}

export interface CancelOrderCustomerInput {
  orderId: string;
  reason?: string;
}

export interface CancelOrderCustomerResult {
  orderId: string;
  outcome: 'CANCELLED_FREE' | 'CANCELLATION_REVIEW';
  refundApproved: boolean;
  message: string;
}

/**
 * Regla RN-05 / TC-19:
 * - Cancelación gratuita si faltan >= 15 min para llegada Y cocina aún no inició preparación.
 * - Fuera de condición (o si cocina ya inició): pasa a revisión (nunca rechazo ciego).
 * - Compite transaccionalmente con `advanceKdsTicketStatus` (RN-09).
 */
export async function cancelOrderCustomer(
  store: DataStore,
  caller: CallerContext,
  input: CancelOrderCustomerInput,
  clock: Clock = () => Date.now(),
): Promise<CancelOrderCustomerResult> {
  const now = clock();

  return store.runTransaction(async (tx) => {
    const orderPath = `orders/${input.orderId}`;
    const order = await tx.get<OrderDoc>(orderPath);
    if (!order) {
      throw new DomainError('NOT_FOUND', 'Orden no encontrada.');
    }
    assertOrderOwner(order.uid, caller.uid);

    if (
      order.status === 'cancelled' ||
      order.status === 'delivered' ||
      order.status === 'closed_no_show'
    ) {
      throw new DomainError(
        'INVALID_TRANSITION',
        `El pedido ya se encuentra en estado ${order.status}.`,
      );
    }

    const minutesUntilArrival = (order.arrivalAtMs - now) / (60 * 1000);
    const kitchenNotStarted =
      (order.status === 'confirmed' || order.status === 'pending_payment') &&
      !order.prepStartedAtMs;

    if (!kitchenNotStarted || minutesUntilArrival < 15) {
      tx.update(orderPath, {
        cancellationReviewRequested: true,
        version: order.version + 1,
        updatedAtMs: now,
      });
      tx.set(`support_cases/cancel_${input.orderId}`, {
        orderId: input.orderId,
        rid: order.restaurantId,
        uid: caller.uid,
        reason:
          input.reason?.trim() ||
          'Solicitud de cancelación fuera de ventana gratuita o con preparación iniciada.',
        status: 'REVIEW',
        createdAtMs: now,
      });
      return {
        orderId: input.orderId,
        outcome: 'CANCELLATION_REVIEW',
        refundApproved: false,
        message:
          'Tu solicitud pasó a revisión porque faltan menos de 15 minutos o cocina ya inició la preparación.',
      };
    }

    const restPath = `restaurants/${order.restaurantId}`;
    const slotPath = `capacity_slots/${order.slotId}`;
    const restaurant = await tx.get<RestaurantDoc>(restPath);
    const slot = await tx.get<CapacitySlotDoc>(slotPath);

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
      });
    }

    const nextVersion = order.version + 1;
    tx.update(orderPath, {
      status: 'cancelled',
      paymentStatus:
        order.paymentStatus === 'confirmed' ? 'refunded' : order.paymentStatus,
      resourcesReleased: true,
      closedAtMs: now,
      closeReason: input.reason?.trim() || 'customer_free_cancellation',
      version: nextVersion,
      updatedAtMs: now,
    });

    const kdsTicket = await tx.get<KdsTicketDoc>(`kds_tickets/${input.orderId}`);
    if (kdsTicket) {
      tx.update(`kds_tickets/${input.orderId}`, {
        state: 'cancelled',
        version: nextVersion,
        updatedAtMs: now,
      });
    }

    if (order.paymentStatus === 'confirmed') {
      tx.set(`refunds/ref_${input.orderId}`, {
        orderId: input.orderId,
        rid: order.restaurantId,
        amountClp: order.totalClp,
        status: 'APPROVED',
        reason: input.reason?.trim() || 'Cancelación gratuita (>=15 min sin preparación)',
        createdAtMs: now,
      });
    }

    return {
      orderId: input.orderId,
      outcome: 'CANCELLED_FREE',
      refundApproved: order.paymentStatus === 'confirmed',
      message: 'Pedido cancelado gratuitamente y cupo liberado.',
    };
  });
}

export function releaseOrderResourcesInTx(params: {
  tx: { update: (path: string, data: Record<string, unknown>) => void };
  restPath: string;
  restaurant: RestaurantDoc;
  slotPath: string;
  slot: CapacitySlotDoc | null;
  order: OrderDoc;
  fromCommitted: boolean;
  now: number;
  restoreStock?: boolean;
}): void {
  const {
    tx,
    restPath,
    restaurant,
    slotPath,
    slot,
    order,
    fromCommitted,
    now,
    restoreStock = true,
  } = params;

  if (slot) {
    if (fromCommitted) {
      tx.update(slotPath, {
        committedTables: Math.max(0, slot.committedTables - order.neededTables),
        committedKitchenLoad: Math.max(
          0,
          slot.committedKitchenLoad - order.kitchenLoadUnits,
        ),
        updatedAtMs: now,
      });
    } else {
      tx.update(slotPath, {
        heldTables: Math.max(0, slot.heldTables - order.neededTables),
        heldKitchenLoad: Math.max(
          0,
          slot.heldKitchenLoad - order.kitchenLoadUnits,
        ),
        updatedAtMs: now,
      });
    }
  }

  // No devolver stock automáticamente si la comida ya fue preparada (Guía V2.0 secc. 09).
  if (restoreStock && !order.prepStartedAtMs) {
    const nextProducts = restaurant.products.map((p) => {
      const qtyToRestore = order.items
        .filter((i) => i.productId === p.id)
        .reduce((s, i) => s + i.quantity, 0);
      if (qtyToRestore > 0 && typeof p.stock === 'number') {
        return { ...p, stock: p.stock + qtyToRestore };
      }
      return p;
    });
    tx.update(restPath, { products: nextProducts, updatedAtMs: now });
  }
}
