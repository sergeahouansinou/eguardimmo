import type { BadgeTone } from '@eguardimmo/ui';
import { currencyDigits } from '@eguardimmo/api';
import { formatMoney } from '../../../format/money';
import { formatArea, formatNumber } from '../lib/amount';
import { plural } from '../lib/text';
import type { ApiMoney, PortfolioRow } from './api/schemas';

interface Pill {
  label: string;
  tone: BadgeTone;
}

export function exactMoney({ amount, currency }: ApiMoney): string {
  return new Intl.NumberFormat('fr-FR', { style: 'currency', currency })
    .format(amount / 10 ** currencyDigits(currency))
    .replace(/\u202f/g, '\u00a0');
}

export const roundMoney = ({ amount, currency }: ApiMoney): string => formatMoney(amount, currency);

export function typeLabel({ unit }: Pick<PortfolioRow, 'unit'>): string {
  const rooms = unit.characteristics.rooms;
  return unit.unit_type.key === 'apartment' && typeof rooms === 'number' ? `T${String(rooms)}` : unit.unit_type.label;
}

export function unitSummary(row: Pick<PortfolioRow, 'unit'>): string {
  const surface = row.unit.surface_hundredths;
  return surface === null ? typeLabel(row) : `${typeLabel(row)}, ${formatArea(surface / 100)}`;
}

export const cityLine = ({ unit }: Pick<PortfolioRow, 'unit'>): string => `${unit.address.postal_code} ${unit.address.city}`.trim();

export const addressLine = (row: Pick<PortfolioRow, 'unit'>): string => `${row.unit.address.line1}, ${cityLine(row)}`;

export function lettingLabel({ lease }: Pick<PortfolioRow, 'lease'>): string {
  if (lease?.letting === 'furnished') return 'Meublé';
  return lease?.letting === 'unfurnished' ? 'Vide' : '—';
}

export const tenantNames = ({ tenants }: Pick<PortfolioRow, 'tenants'>): string => tenants.map((tenant) => tenant.display_name).join(', ');

export function statePill(row: Pick<PortfolioRow, 'state' | 'debt'>): Pill {
  if (row.state === 'debt' && row.debt) return { label: `Impayé, ${plural(row.debt.days_late, 'jour')}`, tone: 'danger' };
  if (row.state === 'vacant') return { label: 'Vacant', tone: 'neutral' };
  if (row.state === 'notice') return { label: 'Préavis donné', tone: 'warning' };
  return { label: 'À jour', tone: 'success' };
}

export function occupancyPill({ occupancy }: Pick<PortfolioRow, 'occupancy'>): Pill {
  if (occupancy === 'vacant') return { label: 'Vacant', tone: 'neutral' };
  if (occupancy === 'notice') return { label: 'Préavis donné', tone: 'warning' };
  return { label: 'Loué', tone: 'success' };
}

export function rentPill(row: Pick<PortfolioRow, 'lease' | 'debt' | 'rent'>): Pill | null {
  if (!row.lease || !row.rent) return null;
  return row.debt ? { label: `Impayé, ${plural(row.debt.days_late, 'jour')}`, tone: 'danger' } : { label: 'Loyer à jour', tone: 'success' };
}

export type Fee = NonNullable<PortfolioRow['mandate']>['fee'];

export function feeValue(fee: Fee): string | null {
  if (fee.kind === 'flat') return fee.flat_amount ? exactMoney(fee.flat_amount) : null;
  return fee.basis_points === null ? null : `${formatNumber(fee.basis_points / 100, 2)} %`;
}

export function feeDetail(fee: Fee): string {
  const tax = fee.tax_mode === 'incl_tax' ? 'TTC' : 'HT';
  if (fee.kind === 'flat') return `${tax}, forfait du mandat`;
  return `${tax}, ${fee.base === 'rent' ? 'sur le loyer hors charges' : 'sur loyer et charges'}`;
}

export function initials(name: string): string {
  const words = name.split(/\s+/).filter(Boolean);
  return words.length > 1 ? `${words[0]?.charAt(0) ?? ''}${words.at(-1)?.charAt(0) ?? ''}` : name.slice(0, 2);
}

export function monthName(month: string): string {
  return new Intl.DateTimeFormat('fr-FR', { month: 'long', timeZone: 'UTC' }).format(new Date(`${month.slice(0, 7)}-01T00:00:00Z`));
}
