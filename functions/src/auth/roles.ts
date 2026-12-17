import { DomainError } from '../errors';
import { DataStore } from '../store/data_store';
import { MemberDoc } from '../types';

export interface CallerContext {
  uid: string;
  email?: string;
}

export function requireAuth(uid?: string | null, email?: string): CallerContext {
  if (!uid) {
    throw new DomainError(
      'UNAUTHENTICATED',
      'Debes iniciar sesión para ejecutar esta operación.',
    );
  }
  return { uid, email };
}

export async function assertRestaurantRole(
  store: DataStore,
  rid: string,
  uid: string,
  requiredRole: 'admin' | 'kitchen',
): Promise<MemberDoc> {
  const member = await store.get<MemberDoc>(`restaurants/${rid}/members/${uid}`);
  if (!member || !member.active || !Array.isArray(member.roles)) {
    throw new DomainError(
      'FORBIDDEN',
      `No tienes permisos activos para el restaurante ${rid}.`,
    );
  }
  if (!member.roles.includes(requiredRole)) {
    throw new DomainError(
      'FORBIDDEN',
      `Se requiere rol ${requiredRole} en el restaurante ${rid}.`,
    );
  }
  return member;
}

export function assertOrderOwner(orderUid: string, callerUid: string): void {
  if (orderUid !== callerUid) {
    throw new DomainError(
      'FORBIDDEN',
      'No tienes permiso para acceder o modificar un pedido ajeno.',
    );
  }
}
