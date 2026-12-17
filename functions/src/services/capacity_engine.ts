import { DomainError } from '../errors';
import { CapacitySlotDoc, ReservationModality, RestaurantDoc } from '../types';

export const WINDOW_MINUTES = 15;
export const DEFAULT_PREP_MINUTES = 15;
export const INITIAL_MARGIN_MINUTES = 5;
export const HOLD_TTL_MS = 10 * 60 * 1000; // 10 min

const TIME_RE = /^([01]\d|2[0-3]):([0-5]\d)$/;
const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

export function parseTimeToMinutes(hhmm: string): number {
  const m = TIME_RE.exec(hhmm.trim());
  if (!m) {
    throw new DomainError(
      'INVALID_ARGUMENT',
      'La hora debe tener formato HH:MM (ej. 13:15).',
    );
  }
  return Number(m[1]) * 60 + Number(m[2]);
}

export function formatMinutesToTime(totalMinutes: number): string {
  const normalized = ((totalMinutes % (24 * 60)) + 24 * 60) % (24 * 60);
  const h = Math.floor(normalized / 60)
    .toString()
    .padStart(2, '0');
  const min = (normalized % 60).toString().padStart(2, '0');
  return `${h}:${min}`;
}

export function validateDateIso(dateIso: string): string {
  const clean = dateIso.trim();
  if (!DATE_RE.test(clean)) {
    throw new DomainError(
      'INVALID_ARGUMENT',
      'La fecha debe tener formato YYYY-MM-DD.',
    );
  }
  return clean;
}

/**
 * Convierte fecha (YYYY-MM-DD) + hora (HH:MM) a epoch ms UTC asumiendo
 * zona America/Santiago (-03:00 en horario verano / -04:00 invierno; usamos offset configurable o UTC ISO explícito).
 */
export function parseArrivalEpochMs(
  dateIso: string,
  arrivalTime: string,
  utcOffsetMinutes = -180, // America/Santiago verano (UTC-3)
): number {
  const cleanDate = validateDateIso(dateIso);
  const mins = parseTimeToMinutes(arrivalTime);
  const [y, mo, d] = cleanDate.split('-').map(Number);
  const h = Math.floor(mins / 60);
  const mi = mins % 60;
  const utcMs = Date.UTC(y, mo - 1, d, h, mi, 0, 0);
  return utcMs - utcOffsetMinutes * 60 * 1000;
}

export function snapToWindowStart(arrivalMinutes: number): number {
  return Math.floor(arrivalMinutes / WINDOW_MINUTES) * WINDOW_MINUTES;
}

export function buildSlotId(
  rid: string,
  dateIso: string,
  windowStartMin: number,
): string {
  return `${rid}_${dateIso}_${windowStartMin}`;
}

/**
 * Inicio objetivo = llegada - tiempo de preparación - margen inicial (5 min).
 * (Guía V2.0 secc. 09 / Informe V4.3 Tabla 13)
 */
export function computeStartTarget(
  arrivalMinutes: number,
  prepMinutes: number,
  marginMinutes = INITIAL_MARGIN_MINUTES,
): { startTargetTime: string; startTargetMinutes: number } {
  const startTargetMinutes = arrivalMinutes - prepMinutes - marginMinutes;
  const hh = Math.floor((((startTargetMinutes % 1440) + 1440) % 1440) / 60)
    .toString()
    .padStart(2, '0');
  const mm = ((((startTargetMinutes % 1440) + 1440) % 1440) % 60)
    .toString()
    .padStart(2, '0');
  return { startTargetTime: `${hh}:${mm}`, startTargetMinutes };
}

export function computeNeededTables(
  modality: ReservationModality,
  partySize: number,
): number {
  if (modality === 'pickup') return 0; // Retiro consume cocina y stock, nunca mesa.
  return Math.max(1, Math.ceil(partySize / 4));
}

export interface CapacityEvaluation {
  ok: boolean;
  effectiveAltiroTables: number;
  kitchenCapacity: number;
  reason?: string;
}

/**
 * Evalúa si el restaurante tiene capacidad mixta disponible en la ventana.
 * Regla V4.3: las mesas convencionales ocupadas nunca se ofrecen automáticamente
 * y el cupo protegido para altiro se respeta estrictamente.
 */
export function evaluateWindowCapacity(params: {
  restaurant: RestaurantDoc;
  slot: CapacitySlotDoc | null;
  neededTables: number;
  kitchenLoadUnits: number;
}): CapacityEvaluation {
  const { restaurant, slot, neededTables, kitchenLoadUnits } = params;

  const totalTables = Math.max(0, restaurant.totalTables ?? 10);
  const altiroQuota = Math.max(0, restaurant.altiroQuota ?? 4);
  const conventionalLoad = Math.max(0, restaurant.conventionalLoad ?? 0);
  const freePhysicalTables = Math.max(0, totalTables - conventionalLoad);
  const effectiveAltiroTables = Math.min(altiroQuota, freePhysicalTables);

  const kitchenCapacity = Math.max(1, restaurant.kitchenCapacityPerWindow ?? 12);

  const heldTables = slot?.heldTables ?? 0;
  const committedTables = slot?.committedTables ?? 0;
  const heldKitchen = slot?.heldKitchenLoad ?? 0;
  const committedKitchen = slot?.committedKitchenLoad ?? 0;

  if (
    neededTables > 0 &&
    heldTables + committedTables + neededTables > effectiveAltiroTables
  ) {
    return {
      ok: false,
      effectiveAltiroTables,
      kitchenCapacity,
      reason: 'No hay mesas protegidas disponibles en esta ventana horaria.',
    };
  }

  if (heldKitchen + committedKitchen + kitchenLoadUnits > kitchenCapacity) {
    return {
      ok: false,
      effectiveAltiroTables,
      kitchenCapacity,
      reason: 'Capacidad de cocina completa en esta ventana horaria.',
    };
  }

  return { ok: true, effectiveAltiroTables, kitchenCapacity };
}

export function buildAlternativeTimes(
  windowStartMin: number,
  count = 3,
): string[] {
  const out: string[] = [];
  for (let i = 1; i <= count; i++) {
    const nextMin = windowStartMin + i * WINDOW_MINUTES;
    if (nextMin < 23 * 60 + 45) {
      const hh = Math.floor(nextMin / 60)
        .toString()
        .padStart(2, '0');
      const mm = (nextMin % 60).toString().padStart(2, '0');
      out.push(`${hh}:${mm}`);
    }
  }
  return out;
}
