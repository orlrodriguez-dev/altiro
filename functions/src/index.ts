import * as admin from 'firebase-admin';
import { onCall } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';

import { requireAuth } from './auth/roles';
import { toHttpsError } from './errors';
import {
  advanceKdsTicketStatus,
  AdvanceKdsTicketInput,
  registerArrivalAndDelivery,
  RegisterArrivalInput,
} from './services/operations_service';
import {
  cancelOrderCustomer,
  CancelOrderCustomerInput,
  confirmWebpayPayment,
  ConfirmWebpayPaymentInput,
  createOrderHold,
  CreateOrderHoldInput,
  expireStaleHolds,
  initWebpayPayment,
  InitWebpayPaymentInput,
} from './services/orders_service';
import {
  managePremiumSubscription,
  ManagePremiumInput,
  validateCoupon,
  ValidateCouponInput,
} from './services/premium_service';
import { TransbankWebpayPlusAdapter } from './services/webpay_adapter';
import { FirestoreAdminDataStore } from './store/firestore_store';

if (admin.apps.length === 0) {
  admin.initializeApp();
}

const REGION = 'southamerica-west1';

function createStore(): FirestoreAdminDataStore {
  return new FirestoreAdminDataStore(admin.firestore());
}

function createWebpay(): TransbankWebpayPlusAdapter {
  return new TransbankWebpayPlusAdapter(process.env);
}

export const createOrderHoldFn = onCall(
  { region: REGION },
  async (request) => {
    try {
      const caller = requireAuth(request.auth?.uid, request.auth?.token?.email);
      return await createOrderHold(
        createStore(),
        caller,
        request.data as CreateOrderHoldInput,
      );
    } catch (err) {
      throw toHttpsError(err);
    }
  },
);

export const initWebpayPaymentFn = onCall(
  { region: REGION, secrets: ['WEBPAY_COMMERCE_CODE', 'WEBPAY_API_KEY'] },
  async (request) => {
    try {
      const caller = requireAuth(request.auth?.uid, request.auth?.token?.email);
      return await initWebpayPayment(
        createStore(),
        createWebpay(),
        caller,
        request.data as InitWebpayPaymentInput,
      );
    } catch (err) {
      throw toHttpsError(err);
    }
  },
);

export const confirmWebpayPaymentFn = onCall(
  { region: REGION, secrets: ['WEBPAY_COMMERCE_CODE', 'WEBPAY_API_KEY'] },
  async (request) => {
    try {
      const caller = requireAuth(request.auth?.uid, request.auth?.token?.email);
      return await confirmWebpayPayment(
        createStore(),
        createWebpay(),
        caller,
        request.data as ConfirmWebpayPaymentInput,
      );
    } catch (err) {
      throw toHttpsError(err);
    }
  },
);

export const advanceKdsTicketStatusFn = onCall(
  { region: REGION },
  async (request) => {
    try {
      const caller = requireAuth(request.auth?.uid, request.auth?.token?.email);
      return await advanceKdsTicketStatus(
        createStore(),
        caller,
        request.data as AdvanceKdsTicketInput,
      );
    } catch (err) {
      throw toHttpsError(err);
    }
  },
);

export const registerArrivalAndDeliveryFn = onCall(
  { region: REGION },
  async (request) => {
    try {
      const caller = requireAuth(request.auth?.uid, request.auth?.token?.email);
      return await registerArrivalAndDelivery(
        createStore(),
        caller,
        request.data as RegisterArrivalInput,
      );
    } catch (err) {
      throw toHttpsError(err);
    }
  },
);

export const cancelOrderCustomerFn = onCall(
  { region: REGION },
  async (request) => {
    try {
      const caller = requireAuth(request.auth?.uid, request.auth?.token?.email);
      return await cancelOrderCustomer(
        createStore(),
        caller,
        request.data as CancelOrderCustomerInput,
      );
    } catch (err) {
      throw toHttpsError(err);
    }
  },
);

export const managePremiumSubscriptionFn = onCall(
  { region: REGION, secrets: ['WEBPAY_COMMERCE_CODE', 'WEBPAY_API_KEY'] },
  async (request) => {
    try {
      const caller = requireAuth(request.auth?.uid, request.auth?.token?.email);
      return await managePremiumSubscription(
        createStore(),
        createWebpay(),
        caller,
        request.data as ManagePremiumInput,
      );
    } catch (err) {
      throw toHttpsError(err);
    }
  },
);

export const validateCouponFn = onCall(
  { region: REGION },
  async (request) => {
    try {
      const caller = requireAuth(request.auth?.uid, request.auth?.token?.email);
      return await validateCoupon(
        createStore(),
        caller,
        request.data as ValidateCouponInput,
      );
    } catch (err) {
      throw toHttpsError(err);
    }
  },
);

/** Limpieza programada cada 5 minutos de holds vencidos sin pago. */
export const expireStaleHoldsScheduled = onSchedule(
  { region: REGION, schedule: 'every 5 minutes' },
  async () => {
    await expireStaleHolds(createStore());
  },
);

// Exportaciones con los nombres canónicos del contrato (Guía V2.0 / Bloque 2)
export {
  createOrderHoldFn as createOrderHold,
  initWebpayPaymentFn as initWebpayPayment,
  confirmWebpayPaymentFn as confirmWebpayPayment,
  advanceKdsTicketStatusFn as advanceKdsTicketStatus,
  registerArrivalAndDeliveryFn as registerArrivalAndDelivery,
  cancelOrderCustomerFn as cancelOrderCustomer,
  managePremiumSubscriptionFn as managePremiumSubscription,
  validateCouponFn as validateCoupon,
  expireStaleHoldsScheduled as expireStaleHolds,
};
