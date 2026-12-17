import { HttpsError } from 'firebase-functions/v2/https';
import { DomainErrorCode } from './types';

export class DomainError extends Error {
  constructor(
    public readonly code: DomainErrorCode,
    message: string,
    public readonly details?: Record<string, unknown>,
  ) {
    super(message);
    this.name = 'DomainError';
  }
}

export function toHttpsError(err: unknown): HttpsError {
  if (err instanceof HttpsError) return err;
  if (err instanceof DomainError) {
    const map: Record<
      DomainErrorCode,
      | 'unauthenticated'
      | 'permission-denied'
      | 'invalid-argument'
      | 'not-found'
      | 'failed-precondition'
      | 'aborted'
    > = {
      UNAUTHENTICATED: 'unauthenticated',
      FORBIDDEN: 'permission-denied',
      INVALID_ARGUMENT: 'invalid-argument',
      NOT_FOUND: 'not-found',
      CAPACITY_UNAVAILABLE: 'failed-precondition',
      STOCK_UNAVAILABLE: 'failed-precondition',
      PRICE_CHANGED: 'failed-precondition',
      HOLD_EXPIRED: 'failed-precondition',
      PAYMENT_UNCERTAIN: 'aborted',
      PAYMENT_REJECTED: 'failed-precondition',
      VERSION_CONFLICT: 'aborted',
      INVALID_TRANSITION: 'failed-precondition',
      TOO_EARLY_FOR_NO_SHOW: 'failed-precondition',
      CANCELLATION_REVIEW: 'failed-precondition',
      PREMIUM_INACTIVE: 'failed-precondition',
      COUPON_INVALID: 'failed-precondition',
    };
    return new HttpsError(map[err.code], err.message, {
      domainCode: err.code,
      ...(err.details ?? {}),
    });
  }
  return new HttpsError('internal', 'Error interno en el servidor de altiro.');
}
