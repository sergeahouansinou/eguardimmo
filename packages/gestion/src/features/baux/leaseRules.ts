import { CURRENCIES, formatMoney } from '../../format/money';
import { addDays, addMonths } from '../locataires/kit/dates';
import type { Lease } from './schemas';

export const acceptsAmountEntry = (lease: Pick<Lease, 'currency' | 'unsupported'>): boolean => lease.unsupported === undefined && lease.currency === 'EUR';

export const entryRefusal = (currency: string): string => `Ce bail est tenu en ${currency} : seuls les baux en euros peuvent être modifiés ou révisés pour le moment.`;

export const leaseMoney = (lease: Pick<Lease, 'currency'>) => (minor: number): string => formatMoney(minor, lease.currency);

export function calledPerMonth(leases: readonly Pick<Lease, 'currency' | 'rent' | 'charges'>[]): string {
  return CURRENCIES.flatMap((currency) => {
    const same = leases.filter((lease) => lease.currency === currency);
    return same.length === 0 ? [] : [formatMoney(same.reduce((sum, lease) => sum + lease.rent + lease.charges, 0), currency)];
  }).join(' · ');
}

export const compareRentDescending = (a: Pick<Lease, 'currency' | 'rent'>, b: Pick<Lease, 'currency' | 'rent'>): number =>
  CURRENCIES.indexOf(a.currency) - CURRENCIES.indexOf(b.currency) || b.rent - a.rent;

export function findOverlap(all: readonly Lease[], fields: Pick<Lease, 'unitId' | 'start' | 'end' | 'status'>, selfId?: string): Lease | undefined {
  if (fields.status === 'brouillon') return undefined;
  return all.find(
    (other) => other.id !== selfId && other.unitId === fields.unitId && (other.status === 'en_cours' || other.status === 'preavis' || other.status === 'a_venir') && other.end >= fields.start && other.start <= fields.end,
  );
}

export const isRunningLease = (lease: Pick<Lease, 'status' | 'archived'>): boolean => !lease.archived && (lease.status === 'en_cours' || lease.status === 'preavis');

export const REVISION_WINDOW_DAYS = 60;
export const END_WINDOW_MONTHS = 6;

export const needsRevision = (lease: Pick<Lease, 'status' | 'archived' | 'nextRevision' | 'unsupported'>, today: string): boolean =>
  isRunningLease(lease) && lease.unsupported === undefined && lease.nextRevision !== null && lease.nextRevision <= addDays(today, REVISION_WINDOW_DAYS);

export const endsWithinSixMonths = (lease: Pick<Lease, 'status' | 'archived' | 'end' | 'unsupported'>, today: string): boolean =>
  isRunningLease(lease) && lease.unsupported === undefined && lease.end >= today && lease.end <= addMonths(today, END_WINDOW_MONTHS);

export const hasDebt = (lease: Pick<Lease, 'status' | 'archived' | 'balance'>): boolean => isRunningLease(lease) && lease.balance < 0;

export function debtTotal(leases: readonly Pick<Lease, 'currency' | 'balance'>[]): string {
  return CURRENCIES.flatMap((currency) => {
    const same = leases.filter((lease) => lease.currency === currency);
    return same.length === 0 ? [] : [formatMoney(-same.reduce((sum, lease) => sum + lease.balance, 0), currency)];
  }).join(' · ');
}

export const isArchivable = (lease: Pick<Lease, 'status'>): boolean => lease.status === 'termine' || lease.status === 'brouillon';

export type StagedLease = Pick<Lease, 'unitId' | 'start' | 'end'>;

export interface ImportClash {
  start: string;
  end: string;
  reference: string | null;
}

export function findImportClash(existing: readonly Lease[], staged: readonly StagedLease[], fields: Pick<Lease, 'unitId' | 'start' | 'end' | 'status'>): ImportClash | undefined {
  const lease = findOverlap(existing, fields);
  if (lease) return { start: lease.start, end: lease.end, reference: lease.reference };
  const batch = staged.find((other) => other.unitId === fields.unitId && other.end >= fields.start && other.start <= fields.end);
  return batch ? { start: batch.start, end: batch.end, reference: null } : undefined;
}
