export type ReservationModality = 'dineIn' | 'pickup';

export type OrderStatus =
  | 'pending_payment'
  | 'confirmed'
  | 'preparing'
  | 'ready'
  | 'delivered'
  | 'cancelled'
  | 'closed_no_show'
  | 'refund_review';

export type PaymentStatus =
  | 'pending'
  | 'confirmed'
  | 'rejected'
  | 'uncertain'
  | 'expired'
  | 'refunded';

export type DomainErrorCode =
  | 'UNAUTHENTICATED'
  | 'FORBIDDEN'
  | 'INVALID_ARGUMENT'
  | 'NOT_FOUND'
  | 'CAPACITY_UNAVAILABLE'
  | 'STOCK_UNAVAILABLE'
  | 'PRICE_CHANGED'
  | 'HOLD_EXPIRED'
  | 'PAYMENT_UNCERTAIN'
  | 'PAYMENT_REJECTED'
  | 'VERSION_CONFLICT'
  | 'INVALID_TRANSITION'
  | 'TOO_EARLY_FOR_NO_SHOW'
  | 'CANCELLATION_REVIEW'
  | 'PREMIUM_INACTIVE'
  | 'COUPON_INVALID';

export interface RestaurantProductDoc {
  id: string;
  name: string;
  category: string;
  priceClp: number;
  emoji: string;
  stock: number;
  available?: boolean;
  prepMin?: number;
}

export interface RestaurantDoc {
  name: string;
  type: string;
  emoji: string;
  approved: boolean;
  available: boolean;
  premium?: boolean;
  totalTables: number;
  altiroQuota: number;
  conventionalLoad: number;
  toleranceMin: number;
  kitchenCapacityPerWindow?: number;
  products: RestaurantProductDoc[];
}

export interface MemberDoc {
  uid: string;
  name?: string;
  email?: string;
  roles: string[];
  active: boolean;
}

export interface CapacitySlotDoc {
  rid: string;
  slotDate: string; // YYYY-MM-DD
  windowStartMin: number; // e.g., 795 for 13:15
  heldTables: number;
  committedTables: number;
  heldKitchenLoad: number;
  committedKitchenLoad: number;
  updatedAtMs: number;
}

export interface OrderItemInput {
  productId: string;
  personIndex: number;
  quantity: number;
  note?: string;
}

export interface OrderItemDoc extends OrderItemInput {
  name: string;
  priceClp: number;
  note: string;
}

export interface OrderDoc {
  uid: string;
  orderCode: string;
  restaurantId: string;
  restaurantName: string;
  restaurantEmoji: string;
  reservationDateIso: string; // YYYY-MM-DD
  arrivalTime: string; // HH:MM
  arrivalAtMs: number;
  startTargetTime: string; // HH:MM
  startTargetAtMs: number;
  slotId: string;
  neededTables: number;
  kitchenLoadUnits: number;
  modality: ReservationModality;
  partySize: number;
  guestNames: string[];
  items: OrderItemDoc[];
  subtotalClp: number;
  discountClp: number;
  totalClp: number;
  commissionClp: number;
  estimatedPspFeeClp: number;
  expectedNetClp: number;
  couponCode?: string;
  status: OrderStatus;
  paymentStatus: PaymentStatus;
  holdExpiresAtMs: number;
  resourcesReleased: boolean;
  arrived: boolean;
  arrivedAtMs?: number;
  lateNoticeSentAtMs?: number;
  prepStartedAtMs?: number;
  closedAtMs?: number;
  closeReason?: string;
  cancellationReviewRequested?: boolean;
  paymentToken?: string;
  authorName: string;
  reviewed: boolean;
  version: number;
  createdAtMs: number;
  updatedAtMs: number;
}

/** Proyección mínima de comanda para cocina (sin precios ni datos de contacto). */
export interface KdsTicketDoc {
  rid: string;
  orderId: string;
  orderCode: string;
  arrivalTime: string;
  startTargetTime: string;
  startTargetAtMs: number;
  modality: ReservationModality;
  partySize: number;
  guestNames: string[];
  items: Array<{
    name: string;
    quantity: number;
    personIndex: number;
    note: string;
  }>;
  state: OrderStatus;
  version: number;
  updatedAtMs: number;
}

export interface PaymentDoc {
  orderId?: string;
  subscriptionRid?: string;
  purpose: 'ORDER' | 'PREMIUM';
  provider: 'WEBPAY_PLUS';
  amountClp: number;
  token: string;
  checkoutUrl: string;
  status: 'PENDING' | 'AUTHORIZED' | 'REJECTED' | 'UNCERTAIN';
  idempotencyKey: string;
  responseCode?: number;
  createdAtMs: number;
  updatedAtMs: number;
}

export interface SubscriptionDoc {
  rid: string;
  state: 'INACTIVE' | 'PENDING_PAYMENT' | 'ACTIVE' | 'CANCELLED_AT_PERIOD_END';
  netPriceClp: number;
  ivaClp: number;
  totalClp: number;
  periodStartMs: number;
  periodEndMs: number;
  cancelAtPeriodEnd: boolean;
  lastPaymentToken?: string;
  updatedAtMs: number;
}

export interface CouponDoc {
  rid: string;
  code: string;
  discountPercent: number;
  minimumClp: number;
  validFromMs: number;
  validToMs: number;
  maxUses: number;
  usedCount: number;
  active: boolean;
}
