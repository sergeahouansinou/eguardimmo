import { currencyDigits } from '@eguardimmo/api';
import type { BadgeTone } from '@eguardimmo/ui';
import type { Currency } from '../../../format/money';
import { formatDateFr } from '../kit/dates';
import type { TenantRow } from './api/schemas';

export function exactMoney({ amount, currency }: { amount: number; currency: Currency }): string {
  return new Intl.NumberFormat('fr-FR', { style: 'currency', currency })
    .format(amount / 10 ** currencyDigits(currency))
    .replace(/ /g, ' ');
}

export const initialsFrom = (name: string): string =>
  name
    .split(' ')
    .filter(Boolean)
    .map((word) => word.charAt(0))
    .join('');

export const letting: Record<'furnished' | 'unfurnished', string> = { furnished: 'Meublé', unfurnished: 'Vide' };

export const tenantKind: Record<TenantRow['kind'], string> = { person: 'Particulier', company: 'Société' };

export const days = (count: number): string => `${String(count)} ${count > 1 ? 'jours' : 'jour'}`;

export function situationOf(row: TenantRow): { label: string; tone: BadgeTone } {
  if (row.state === 'former') return { label: 'Ancien locataire', tone: 'neutral' };
  if (row.state === 'without_lease') return { label: 'Sans bail', tone: 'neutral' };
  if (row.debt) return { label: `Impayé, ${days(row.debt.days_late)}`, tone: 'danger' };
  if (row.state === 'notice') return { label: 'Préavis donné', tone: 'warning' };
  if (row.state === 'upcoming') return { label: 'Entrée à venir', tone: 'info' };
  if (row.state === 'unpaid') return { label: 'Impayé', tone: 'danger' };
  return { label: 'À jour', tone: 'success' };
}

export function unitTitle(row: Pick<TenantRow, 'unit' | 'lease'>): string {
  if (!row.unit) return 'Aucun logement';
  const kind = row.lease?.letting ? ` · ${letting[row.lease.letting]}` : '';
  return `${row.unit.reference}${kind}`;
}

export const unitAddress = (row: Pick<TenantRow, 'unit'>): string | null => (row.unit ? `${row.unit.address.line1}, ${row.unit.address.city}` : null);

export const sinceLabel = (since: string | null): string => (since ? `depuis le ${formatDateFr(since)}` : 'aucun bail');

export const monthName = (isoDate: string): string =>
  new Intl.DateTimeFormat('fr-FR', { month: 'long', timeZone: 'UTC' }).format(new Date(`${isoDate.slice(0, 7)}-15T12:00:00Z`));
