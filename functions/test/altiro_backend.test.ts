import assert from 'node:assert/strict';
import test from 'node:test';

import { DomainError } from '../src/errors';
import {
  advanceKdsTicketStatus,
  registerArrivalAndDelivery,
} from '../src/services/operations_service';
import {
  cancelOrderCustomer,
  confirmWebpayPayment,
  createOrderHold,
  expireStaleHolds,
  initWebpayPayment,
} from '../src/services/orders_service';
import {
  managePremiumSubscription,
  PREMIUM_TOTAL_CLP,
  validateCoupon,
} from '../src/services/premium_service';
import {
  WebpayAdapter,
  WebpayCommitResult,
  WebpayCreateRequest,
  WebpayCreateResponse,
} from '../src/services/webpay_adapter';
import { InMemoryTransactionalStore } from '../src/store/in_memory_store';
import {
  CapacitySlotDoc,
  KdsTicketDoc,
  OrderDoc,
  RestaurantDoc,
} from '../src/types';

class StubWebpayAdapter implements WebpayAdapter {
  public commitOutcome: WebpayCommitResult['status'] = 'AUTHORIZED';
  public overrideAmount?: number;
  public createCalls = 0;
  public commitCalls = 0;
  private readonly tokens = new Map<string, WebpayCreateRequest>();

  async createTransaction(
    req: WebpayCreateRequest,
  ): Promise<WebpayCreateResponse> {
    this.createCalls++;
    const token = `tok_${req.buyOrder}_${this.createCalls}`;
    this.tokens.set(token, req);
    return {
      token,
      checkoutUrl: `https://webpay3gint.transbank.cl/webpayserver/initTransaction?token_ws=${token}`,
    };
  }

  async commitTransaction(token: string): Promise<WebpayCommitResult> {
    this.commitCalls++;
    const req = this.tokens.get(token);
    const amountClp = this.overrideAmount ?? req?.amountClp ?? 0;
    return {
      status: this.commitOutcome,
      responseCode: this.commitOutcome === 'AUTHORIZED' ? 0 : -1,
      amountClp,
      buyOrder: req?.buyOrder ?? 'unknown',
    };
  }

  async getTransactionStatus(token: string): Promise<WebpayCommitResult> {
    return this.commitTransaction(token);
  }
}

function createSeededStore(): InMemoryTransactionalStore {
  const store = new InMemoryTransactionalStore();

  const burger: RestaurantDoc = {
    name: 'Burger Master',
    type: 'Hamburguesas',
    emoji: '🍔',
    approved: true,
    available: true,
    premium: false,
    totalTables: 10,
    altiroQuota: 4,
    conventionalLoad: 6, // 10 - 6 = 4 mesas libres; cupo protegido = 4
    toleranceMin: 15,
    kitchenCapacityPerWindow: 12,
    products: [
      {
        id: 'b1',
        name: 'Hamburguesa clásica',
        category: 'Hamburguesas',
        priceClp: 6990,
        emoji: '🍔',
        stock: 10,
        available: true,
        prepMin: 15,
      },
      {
        id: 'b2',
        name: 'Papas fritas',
        category: 'Acompañamientos',
        priceClp: 2490,
        emoji: '🍟',
        stock: 10,
        available: true,
        prepMin: 10,
      },
    ],
  };

  store.seed('restaurants/burger', burger as unknown as Record<string, unknown>);
  store.seed('restaurants/burger/members/admin-burger', {
    uid: 'admin-burger',
    roles: ['admin', 'kitchen'],
    active: true,
  });
  store.seed('restaurants/burger/members/kitchen-burger', {
    uid: 'kitchen-burger',
    roles: ['kitchen'],
    active: true,
  });

  // Segundo local para pruebas de aislamiento (TC-09 / TC-11)
  store.seed('restaurants/pizza', {
    ...burger,
    name: 'Pizza de Barrio',
  } as unknown as Record<string, unknown>);
  store.seed('restaurants/pizza/members/kitchen-pizza', {
    uid: 'kitchen-pizza',
    roles: ['kitchen'],
    active: true,
  });

  return store;
}

// ============================================================================
// TC-07 / TC-17: Concurrencia sobre último cupo sin sobreventa + Retiro sin mesa
// ============================================================================
test('TC-07/17: dos solicitudes simultáneas por la última mesa -> solo una confirma y la otra recibe alternativas', async () => {
  const store = createSeededStore();
  // Configuramos solo 1 mesa libre en el cupo protegido (altiroQuota=1)
  await store.update('restaurants/burger', { altiroQuota: 1 });

  const baseNow = Date.parse('2026-12-17T15:00:00.000Z'); // 12:00 Santiago (UTC-3)
  const clock = () => baseNow;

  const reqA = createOrderHold(
    store,
    { uid: 'user-a' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '13:15',
      modality: 'dineIn',
      partySize: 2,
      guestNames: ['Ana', 'Luis'],
      items: [{ productId: 'b1', personIndex: 0, quantity: 1 }],
    },
    clock,
  );

  const reqB = createOrderHold(
    store,
    { uid: 'user-b' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '13:15',
      modality: 'dineIn',
      partySize: 2,
      guestNames: ['Pedro', 'Sofía'],
      items: [{ productId: 'b1', personIndex: 0, quantity: 1 }],
    },
    clock,
  );

  const settled = await Promise.allSettled([reqA, reqB]);
  const fulfilled = settled.filter((r) => r.status === 'fulfilled');
  const rejected = settled.filter((r) => r.status === 'rejected');

  assert.equal(fulfilled.length, 1, 'Solo una solicitud debe obtener la última mesa');
  assert.equal(rejected.length, 1, 'La segunda solicitud debe ser rechazada sin sobreventa');

  const reason = (rejected[0] as PromiseRejectedResult).reason;
  assert.ok(reason instanceof DomainError);
  assert.equal(reason.code, 'CAPACITY_UNAVAILABLE');
  assert.ok(Array.isArray(reason.details?.alternatives));
  assert.equal((reason.details?.alternatives as string[]).length, 3);

  // Verificar que modalidad RETIRO (pickup) aún puede reservar cocina+stock sin consumir mesa
  const pickupHold = await createOrderHold(
    store,
    { uid: 'user-pickup' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '13:15',
      modality: 'pickup',
      partySize: 1,
      guestNames: ['Camila'],
      items: [{ productId: 'b2', personIndex: 0, quantity: 1 }],
    },
    clock,
  );
  assert.equal(pickupHold.startTargetTime, '12:55'); // 13:15 - 15 prep - 5 margen
  const slot = await store.get<CapacitySlotDoc>(
    `capacity_slots/${pickupHold.slotId}`,
  );
  assert.equal(slot?.heldTables, 1, 'Pickup no debe sumar mesas');
  assert.equal(slot?.heldKitchenLoad, 2, 'Pickup sí suma carga de cocina');
});

// ============================================================================
// TC-02 / TC-03 / TC-21: Pago aprobado, rechazado, incierto, idempotencia y expiración de holds
// ============================================================================
test('TC-02/03/21: sin pago confirmado nunca se crea kds_tickets; aprobado es idempotente; rechazado libera cupo; incierto mantiene revisión', async () => {
  const store = createSeededStore();
  const webpay = new StubWebpayAdapter();
  let now = Date.parse('2026-12-17T15:00:00.000Z');
  const clock = () => now;

  // 1. Crear hold -> NO debe existir kds_tickets todavía
  const hold1 = await createOrderHold(
    store,
    { uid: 'user-1' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '13:30',
      modality: 'dineIn',
      partySize: 2,
      guestNames: ['P1', 'P2'],
      items: [{ productId: 'b1', personIndex: 0, quantity: 2 }],
    },
    clock,
  );
  assert.equal(await store.get(`kds_tickets/${hold1.orderId}`), null);

  // 2. Iniciar pago e intentar pago RECHAZADO -> libera cupo y stock, NO crea KDS
  const init1 = await initWebpayPayment(
    store,
    webpay,
    { uid: 'user-1' },
    { orderId: hold1.orderId, returnUrl: 'https://altiro.cl/return' },
    clock,
  );
  webpay.commitOutcome = 'REJECTED';
  const resRej = await confirmWebpayPayment(
    store,
    webpay,
    { uid: 'user-1' },
    { orderId: hold1.orderId, token: init1.token },
    clock,
  );
  assert.equal(resRej.paymentStatus, 'rejected');
  assert.equal(resRej.kdsTicketCreated, false);
  assert.equal(await store.get(`kds_tickets/${hold1.orderId}`), null);

  const restAfterReject = await store.get<RestaurantDoc>('restaurants/burger');
  assert.equal(restAfterReject?.products[0].stock, 10, 'Stock restaurado tras rechazo');

  // 3. Nuevo hold -> pago INCIERTO -> NO crea KDS, NO libera cupo todavía
  const hold2 = await createOrderHold(
    store,
    { uid: 'user-1' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '13:30',
      modality: 'dineIn',
      partySize: 1,
      guestNames: ['P1'],
      items: [{ productId: 'b1', personIndex: 0, quantity: 1 }],
    },
    clock,
  );
  const init2 = await initWebpayPayment(
    store,
    webpay,
    { uid: 'user-1' },
    { orderId: hold2.orderId, returnUrl: 'https://altiro.cl/return' },
    clock,
  );
  webpay.commitOutcome = 'UNCERTAIN';
  const resUnc = await confirmWebpayPayment(
    store,
    webpay,
    { uid: 'user-1' },
    { orderId: hold2.orderId, token: init2.token },
    clock,
  );
  assert.equal(resUnc.paymentStatus, 'uncertain');
  assert.equal(resUnc.kdsTicketCreated, false);
  assert.equal(await store.get(`kds_tickets/${hold2.orderId}`), null);

  // 4. Conciliar pago incierto cuando PSP responde AUTHORIZED -> crea KDS y es idempotente al repetir
  webpay.commitOutcome = 'AUTHORIZED';
  const resOk = await confirmWebpayPayment(
    store,
    webpay,
    { uid: 'user-1' },
    { orderId: hold2.orderId, token: init2.token },
    clock,
  );
  assert.equal(resOk.paymentStatus, 'confirmed');
  assert.equal(resOk.kdsTicketCreated, true);
  assert.equal(resOk.idempotentReplay, false);

  const ticket = await store.get<KdsTicketDoc>(`kds_tickets/${hold2.orderId}`);
  assert.ok(ticket, 'Comanda KDS creada tras pago confirmado');
  assert.equal('totalClp' in (ticket as unknown as Record<string, unknown>), false);

  // Repetir confirmWebpayPayment no debe duplicar ni volver a cobrar
  const commitsBeforeReplay = webpay.commitCalls;
  const replay = await confirmWebpayPayment(
    store,
    webpay,
    { uid: 'user-1' },
    { orderId: hold2.orderId, token: init2.token },
    clock,
  );
  assert.equal(replay.idempotentReplay, true);
  assert.equal(webpay.commitCalls, commitsBeforeReplay);

  // 5. expireStaleHolds libera un hold vencido (>10 min sin pago)
  const hold3 = await createOrderHold(
    store,
    { uid: 'user-2' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '14:00',
      modality: 'dineIn',
      partySize: 1,
      guestNames: ['P3'],
      items: [{ productId: 'b2', personIndex: 0, quantity: 2 }],
    },
    clock,
  );
  now += 11 * 60 * 1000; // +11 minutos
  const exp = await expireStaleHolds(store, clock);
  assert.equal(exp.expiredCount, 1);
  assert.deepEqual(exp.expiredOrderIds, [hold3.orderId]);
  const restAfterExpire = await store.get<RestaurantDoc>('restaurants/burger');
  assert.equal(restAfterExpire?.products[1].stock, 10);
});

// ============================================================================
// TC-09 / TC-11: Aislamiento por rol y por restaurante
// ============================================================================
test('TC-09/11: usuario de otro restaurante o comensal no puede avanzar KDS ni hacer check-in ajeno', async () => {
  const store = createSeededStore();
  const webpay = new StubWebpayAdapter();
  const now = Date.parse('2026-12-17T15:00:00.000Z');
  const clock = () => now;

  const hold = await createOrderHold(
    store,
    { uid: 'diner-1' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '13:30',
      modality: 'dineIn',
      partySize: 1,
      guestNames: ['Ana'],
      items: [{ productId: 'b1', personIndex: 0, quantity: 1 }],
    },
    clock,
  );
  const init = await initWebpayPayment(
    store,
    webpay,
    { uid: 'diner-1' },
    { orderId: hold.orderId, returnUrl: 'https://altiro.cl/r' },
    clock,
  );
  await confirmWebpayPayment(
    store,
    webpay,
    { uid: 'diner-1' },
    { orderId: hold.orderId, token: init.token },
    clock,
  );

  // Cocina de OTRO restaurante (pizza) intenta operar comanda de burger -> FORBIDDEN
  await assert.rejects(
    () =>
      advanceKdsTicketStatus(
        store,
        { uid: 'kitchen-pizza' },
        { orderId: hold.orderId, nextStatus: 'preparing' },
        clock,
      ),
    (err: unknown) => err instanceof DomainError && err.code === 'FORBIDDEN',
  );

  // Cocina de burger intenta usar operación de admin (check_in) -> FORBIDDEN
  await assert.rejects(
    () =>
      registerArrivalAndDelivery(
        store,
        { uid: 'kitchen-burger' },
        { orderId: hold.orderId, action: 'check_in' },
        clock,
      ),
    (err: unknown) => err instanceof DomainError && err.code === 'FORBIDDEN',
  );

  // Otro comensal intenta cancelar el pedido de diner-1 -> FORBIDDEN
  await assert.rejects(
    () =>
      cancelOrderCustomer(
        store,
        { uid: 'diner-other' },
        { orderId: hold.orderId },
        clock,
      ),
    (err: unknown) => err instanceof DomainError && err.code === 'FORBIDDEN',
  );

  // Cocina autorizada de burger sí avanza estados y sincroniza orders + kds_tickets
  const prep = await advanceKdsTicketStatus(
    store,
    { uid: 'kitchen-burger' },
    { orderId: hold.orderId, nextStatus: 'preparing' },
    clock,
  );
  assert.equal(prep.status, 'preparing');
  const syncedTicket = await store.get<KdsTicketDoc>(`kds_tickets/${hold.orderId}`);
  const syncedOrder = await store.get<OrderDoc>(`orders/${hold.orderId}`);
  assert.equal(syncedTicket?.state, 'preparing');
  assert.equal(syncedOrder?.status, 'preparing');
});

// ============================================================================
// TC-18 / TC-19 / TC-20: Cancelación >=15 min, carrera con KDS, aviso +15 y no-show +20
// ============================================================================
test('TC-18/19/20: cancelación gratuita >=15 min sin preparación; revisión si ya inició cocina; no-show bloqueado a +19 y permitido a +20', async () => {
  const store = createSeededStore();
  const webpay = new StubWebpayAdapter();
  // Llegada 13:30 Santiago = 16:30 UTC
  let now = Date.parse('2026-12-17T16:00:00.000Z'); // 13:00 Santiago (-30 min)
  const clock = () => now;

  // Pedido A: cancelación gratuita a -30 min antes de iniciar cocina
  const holdA = await createOrderHold(
    store,
    { uid: 'diner-a' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '13:30',
      modality: 'dineIn',
      partySize: 2,
      guestNames: ['A1', 'A2'],
      items: [{ productId: 'b1', personIndex: 0, quantity: 1 }],
    },
    clock,
  );
  const initA = await initWebpayPayment(
    store,
    webpay,
    { uid: 'diner-a' },
    { orderId: holdA.orderId, returnUrl: 'https://altiro.cl/r' },
    clock,
  );
  await confirmWebpayPayment(
    store,
    webpay,
    { uid: 'diner-a' },
    { orderId: holdA.orderId, token: initA.token },
    clock,
  );

  const cancelFree = await cancelOrderCustomer(
    store,
    { uid: 'diner-a' },
    { orderId: holdA.orderId, reason: 'Cambio de horario' },
    clock,
  );
  assert.equal(cancelFree.outcome, 'CANCELLED_FREE');
  assert.equal(cancelFree.refundApproved, true);

  // Pedido B: cocina inicia preparación -> cancelación pasa a revisión (no rechazo ciego)
  const holdB = await createOrderHold(
    store,
    { uid: 'diner-b' },
    {
      restaurantId: 'burger',
      reservationDateIso: '2026-12-17',
      arrivalTime: '13:30',
      modality: 'dineIn',
      partySize: 2,
      guestNames: ['B1', 'B2'],
      items: [{ productId: 'b1', personIndex: 0, quantity: 1 }],
    },
    clock,
  );
  const initB = await initWebpayPayment(
    store,
    webpay,
    { uid: 'diner-b' },
    { orderId: holdB.orderId, returnUrl: 'https://altiro.cl/r' },
    clock,
  );
  await confirmWebpayPayment(
    store,
    webpay,
    { uid: 'diner-b' },
    { orderId: holdB.orderId, token: initB.token },
    clock,
  );

  await advanceKdsTicketStatus(
    store,
    { uid: 'kitchen-burger' },
    { orderId: holdB.orderId, nextStatus: 'preparing' },
    clock,
  );

  const cancelReview = await cancelOrderCustomer(
    store,
    { uid: 'diner-b' },
    { orderId: holdB.orderId },
    clock,
  );
  assert.equal(cancelReview.outcome, 'CANCELLATION_REVIEW');
  assert.equal(cancelReview.refundApproved, false);

  // TC-18: Atraso y no-show en Pedido B (llegada 16:30 UTC)
  // A +15 min (16:45 UTC): aviso permitido
  now = Date.parse('2026-12-17T16:45:00.000Z');
  const notice = await registerArrivalAndDelivery(
    store,
    { uid: 'admin-burger' },
    { orderId: holdB.orderId, action: 'late_notice' },
    clock,
  );
  assert.equal(notice.minutesLate, 15);

  // A +19 min (16:49 UTC): cierre por inasistencia BLOQUEADO
  now = Date.parse('2026-12-17T16:49:00.000Z');
  await assert.rejects(
    () =>
      registerArrivalAndDelivery(
        store,
        { uid: 'admin-burger' },
        {
          orderId: holdB.orderId,
          action: 'close_no_show',
          reason: 'Cliente no contestó llamada',
        },
        clock,
      ),
    (err: unknown) =>
      err instanceof DomainError && err.code === 'TOO_EARLY_FOR_NO_SHOW',
  );

  // A +20 min (16:50 UTC): cierre por inasistencia PERMITIDO con motivo
  now = Date.parse('2026-12-17T16:50:00.000Z');
  const closed = await registerArrivalAndDelivery(
    store,
    { uid: 'admin-burger' },
    {
      orderId: holdB.orderId,
      action: 'close_no_show',
      reason: 'Sin llegada a +20 min tras contacto telefónico',
    },
    clock,
  );
  assert.equal(closed.status, 'closed_no_show');
});

// ============================================================================
// TC-13 / TC-16: Suscripción Premium ($47.600) y validación de cupones en servidor
// ============================================================================
test('TC-13/16: Premium cobra $47.600, no crea KDS y habilita cupones validados en servidor', async () => {
  const store = createSeededStore();
  const webpay = new StubWebpayAdapter();
  const now = Date.parse('2026-12-17T15:00:00.000Z');
  const clock = () => now;

  store.seed('coupons/burger_ALTIRO10', {
    rid: 'burger',
    code: 'ALTIRO10',
    discountPercent: 10,
    minimumClp: 5000,
    validFromMs: now - 3600_000,
    validToMs: now + 86400_000,
    maxUses: 5,
    usedCount: 0,
    active: true,
  });

  // Sin Premium activo, el cupón es rechazado
  await assert.rejects(
    () =>
      validateCoupon(
        store,
        { uid: 'diner-1' },
        { rid: 'burger', code: 'ALTIRO10', subtotalClp: 8000 },
        clock,
      ),
    (err: unknown) =>
      err instanceof DomainError && err.code === 'PREMIUM_INACTIVE',
  );

  // Checkout + confirmación Webpay Premium
  const checkout = await managePremiumSubscription(
    store,
    webpay,
    { uid: 'admin-burger' },
    { rid: 'burger', action: 'create_checkout' },
    clock,
  );
  assert.equal(checkout.totalClp, PREMIUM_TOTAL_CLP); // 47.600

  const activated = await managePremiumSubscription(
    store,
    webpay,
    { uid: 'admin-burger' },
    {
      rid: 'burger',
      action: 'confirm_payment',
      paymentToken: checkout.token,
    },
    clock,
  );
  assert.equal(activated.state, 'ACTIVE');

  // Nunca crea comandas en kds_tickets
  const kdsDocs = await store.query('kds_tickets', []);
  assert.equal(kdsDocs.length, 0);

  // Ahora el cupón sí valida y calcula 10% en servidor
  const couponRes = await validateCoupon(
    store,
    { uid: 'diner-1' },
    { rid: 'burger', code: 'ALTIRO10', subtotalClp: 8000 },
    clock,
  );
  assert.equal(couponRes.discountClp, 800);
  assert.equal(couponRes.finalTotalClp, 7200);
});
