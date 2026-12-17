import { assertRestaurantRole, CallerContext } from '../auth/roles';
import { DomainError } from '../errors';
import { Clock, DataStore, TransactionContext } from '../store/data_store';
import { CouponDoc, PaymentDoc, RestaurantDoc, SubscriptionDoc } from '../types';
import { WebpayAdapter } from './webpay_adapter';

export const PREMIUM_NET_CLP = 40000;
export const PREMIUM_IVA_CLP = 7600; // 19%
export const PREMIUM_TOTAL_CLP = PREMIUM_NET_CLP + PREMIUM_IVA_CLP; // 47.600 CLP

function addOneCalendarMonth(epochMs: number): number {
  const d = new Date(epochMs);
  const next = new Date(d.getTime());
  next.setUTCMonth(next.getUTCMonth() + 1);
  return next.getTime();
}

export interface ManagePremiumInput {
  rid: string;
  action: 'create_checkout' | 'confirm_payment' | 'cancel_renewal';
  returnUrl?: string;
  paymentToken?: string;
  requestId?: string;
}

export interface ManagePremiumResult {
  rid: string;
  action: ManagePremiumInput['action'];
  state: SubscriptionDoc['state'];
  totalClp: number;
  checkoutUrl?: string;
  token?: string;
  periodEndMs?: number;
}

/**
 * Gestión de suscripción altiro Premium ($40.000 + IVA = $47.600) exclusivamente en servidor.
 * Nunca crea comandas en `kds_tickets` ni activa Premium sin autorización Webpay validada.
 */
export async function managePremiumSubscription(
  store: DataStore,
  webpay: WebpayAdapter,
  caller: CallerContext,
  input: ManagePremiumInput,
  clock: Clock = () => Date.now(),
): Promise<ManagePremiumResult> {
  await assertRestaurantRole(store, input.rid, caller.uid, 'admin');
  const now = clock();

  if (input.action === 'create_checkout') {
    const buyOrder = `PREM-${input.rid.slice(0, 8)}-${now.toString().slice(-5)}`;
    const created = await webpay.createTransaction({
      buyOrder,
      sessionId: `${caller.uid}_${input.rid}`,
      amountClp: PREMIUM_TOTAL_CLP,
      returnUrl: input.returnUrl || 'https://altiro-staging.web.app/partners',
    });

    const paymentKey = input.requestId || `prem_${input.rid}_${created.token}`;
    const paymentDoc: PaymentDoc = {
      subscriptionRid: input.rid,
      purpose: 'PREMIUM',
      provider: 'WEBPAY_PLUS',
      amountClp: PREMIUM_TOTAL_CLP,
      token: created.token,
      checkoutUrl: created.checkoutUrl,
      status: 'PENDING',
      idempotencyKey: paymentKey,
      createdAtMs: now,
      updatedAtMs: now,
    };
    await store.set(
      `payments/${paymentKey}`,
      paymentDoc as unknown as Record<string, unknown>,
    );

    return {
      rid: input.rid,
      action: 'create_checkout',
      state: 'PENDING_PAYMENT',
      totalClp: PREMIUM_TOTAL_CLP,
      checkoutUrl: created.checkoutUrl,
      token: created.token,
    };
  }

  if (input.action === 'confirm_payment') {
    if (!input.paymentToken) {
      throw new DomainError(
        'INVALID_ARGUMENT',
        'paymentToken es obligatorio para confirmar suscripción Premium.',
      );
    }
    const existingSub = await store.get<SubscriptionDoc>(
      `subscriptions/${input.rid}`,
    );
    if (
      existingSub &&
      existingSub.lastPaymentToken === input.paymentToken &&
      existingSub.state === 'ACTIVE'
    ) {
      return {
        rid: input.rid,
        action: 'confirm_payment',
        state: 'ACTIVE',
        totalClp: PREMIUM_TOTAL_CLP,
        periodEndMs: existingSub.periodEndMs,
      };
    }

    // Confirmar en PSP FUERA de la transacción Firestore.
    const psp = await webpay.commitTransaction(input.paymentToken);
    if (
      psp.status !== 'AUTHORIZED' ||
      psp.responseCode !== 0 ||
      psp.amountClp !== PREMIUM_TOTAL_CLP
    ) {
      throw new DomainError(
        psp.status === 'UNCERTAIN' ? 'PAYMENT_UNCERTAIN' : 'PAYMENT_REJECTED',
        'El pago de altiro Premium no fue autorizado; la suscripción no se activó.',
      );
    }

    return store.runTransaction(async (tx) => {
      const subPath = `subscriptions/${input.rid}`;
      const restPath = `restaurants/${input.rid}`;
      const currentSub = await tx.get<SubscriptionDoc>(subPath);
      if (
        currentSub &&
        currentSub.lastPaymentToken === input.paymentToken &&
        currentSub.state === 'ACTIVE'
      ) {
        return {
          rid: input.rid,
          action: 'confirm_payment',
          state: 'ACTIVE',
          totalClp: PREMIUM_TOTAL_CLP,
          periodEndMs: currentSub.periodEndMs,
        };
      }

      const baseStart =
        currentSub && currentSub.periodEndMs > now ? currentSub.periodEndMs : now;
      const periodEndMs = addOneCalendarMonth(baseStart);

      const nextSub: SubscriptionDoc = {
        rid: input.rid,
        state: 'ACTIVE',
        netPriceClp: PREMIUM_NET_CLP,
        ivaClp: PREMIUM_IVA_CLP,
        totalClp: PREMIUM_TOTAL_CLP,
        periodStartMs: now,
        periodEndMs,
        cancelAtPeriodEnd: false,
        lastPaymentToken: input.paymentToken,
        updatedAtMs: now,
      };
      tx.set(subPath, nextSub as unknown as Record<string, unknown>);
      tx.update(restPath, {
        premium: true,
        sponsored: true,
        updatedAtMs: now,
      });

      return {
        rid: input.rid,
        action: 'confirm_payment',
        state: 'ACTIVE',
        totalClp: PREMIUM_TOTAL_CLP,
        periodEndMs,
      };
    });
  }

  // cancel_renewal: conserva beneficios hasta periodEnd
  return store.runTransaction(async (tx) => {
    const subPath = `subscriptions/${input.rid}`;
    const sub = await tx.get<SubscriptionDoc>(subPath);
    if (!sub || sub.state !== 'ACTIVE') {
      throw new DomainError(
        'PREMIUM_INACTIVE',
        'El restaurante no posee una suscripción Premium activa.',
      );
    }
    tx.update(subPath, {
      state: 'CANCELLED_AT_PERIOD_END',
      cancelAtPeriodEnd: true,
      updatedAtMs: now,
    });
    return {
      rid: input.rid,
      action: 'cancel_renewal',
      state: 'CANCELLED_AT_PERIOD_END',
      totalClp: PREMIUM_TOTAL_CLP,
      periodEndMs: sub.periodEndMs,
    };
  });
}

export interface ValidateCouponInput {
  rid: string;
  code: string;
  subtotalClp: number;
}

export interface ValidateCouponResult {
  valid: boolean;
  code: string;
  discountPercent: number;
  discountClp: number;
  finalTotalClp: number;
}

export async function validateCoupon(
  store: DataStore,
  caller: CallerContext,
  input: ValidateCouponInput,
  clock: Clock = () => Date.now(),
): Promise<ValidateCouponResult> {
  const now = clock();
  return store.runTransaction(async (tx) => {
    const restaurant = await tx.get<RestaurantDoc>(`restaurants/${input.rid}`);
    if (!restaurant || !restaurant.approved || !restaurant.available) {
      throw new DomainError(
        'COUPON_INVALID',
        'El restaurante no está disponible para canjear cupones.',
      );
    }
    const res = await validateCouponInternal({
      tx,
      rid: input.rid,
      uid: caller.uid,
      code: input.code,
      subtotalClp: input.subtotalClp,
      restaurant,
      now,
    });
    return {
      valid: true,
      code: res.code,
      discountPercent: res.discountPercent,
      discountClp: res.discountClp,
      finalTotalClp: Math.max(0, input.subtotalClp - res.discountClp),
    };
  });
}

export async function validateCouponInternal(params: {
  tx: TransactionContext;
  rid: string;
  uid: string;
  code: string;
  subtotalClp: number;
  restaurant: RestaurantDoc;
  now: number;
}): Promise<{
  couponId: string;
  code: string;
  discountPercent: number;
  discountClp: number;
  nextUsedCount: number;
}> {
  const { tx, rid, uid, subtotalClp, restaurant, now } = params;
  const code = params.code.trim().toUpperCase();
  const couponId = `${rid}_${code}`;

  const sub = await tx.get<SubscriptionDoc>(`subscriptions/${rid}`);
  const premiumValid =
    restaurant.premium === true &&
    sub != null &&
    (sub.state === 'ACTIVE' || sub.state === 'CANCELLED_AT_PERIOD_END') &&
    sub.periodEndMs > now;
  if (!premiumValid) {
    throw new DomainError(
      'PREMIUM_INACTIVE',
      'Las promociones requieren suscripción altiro Premium vigente.',
    );
  }

  const coupon = await tx.get<CouponDoc>(`coupons/${couponId}`);
  if (!coupon || !coupon.active || coupon.rid !== rid) {
    throw new DomainError('COUPON_INVALID', 'Cupón no encontrado o inactivo.');
  }
  if (now < coupon.validFromMs || now > coupon.validToMs) {
    throw new DomainError('COUPON_INVALID', 'El cupón se encuentra vencido.');
  }
  if (coupon.usedCount >= coupon.maxUses) {
    throw new DomainError(
      'COUPON_INVALID',
      'El cupón alcanzó su límite máximo de usos.',
    );
  }
  if (subtotalClp < coupon.minimumClp) {
    throw new DomainError(
      'COUPON_INVALID',
      `El monto mínimo de compra para este cupón es $${coupon.minimumClp}.`,
    );
  }

  const priorRedemption = await tx.get(`redemptions/${couponId}_${uid}`);
  if (priorRedemption) {
    throw new DomainError(
      'COUPON_INVALID',
      'Ya utilizaste este cupón anteriormente.',
    );
  }

  const discountClp = Math.round((subtotalClp * coupon.discountPercent) / 100);
  return {
    couponId,
    code,
    discountPercent: coupon.discountPercent,
    discountClp,
    nextUsedCount: coupon.usedCount + 1,
  };
}
