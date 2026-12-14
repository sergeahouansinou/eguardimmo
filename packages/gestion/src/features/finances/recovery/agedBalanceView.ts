import { normalizeSearchText } from '@eguardimmo/shell';
import type { SavedViewFilters } from '@eguardimmo/shell';
import { NEXT_STEPS, SEARCH_FIELDS } from './debtModel';
import type { NextStep, SearchField } from './debtModel';
import { nextStepLabel } from './debtLabels';
import { atLeast, parseMinimum } from './minimum';
import type { Minimum } from './minimum';
import type { AgedBalanceRow, AgingBucket, Money } from './model';

export const GROUPS = ['tenant', 'mandant', 'property'] as const;
export type GroupBy = (typeof GROUPS)[number];

export const ALL = 'tous';
export const NO_MANDANT = '__sans_mandant__';
export const NO_STEP = 'none';
const NO_GROUP = '__none__';

export const TRANCHES = ['0_30', '31_90', '31_60', '61_90', 'over_90'] as const;
export type Tranche = (typeof TRANCHES)[number] | typeof ALL;
export const BALANCE_SORTS = ['total', 'tenant', 'payment'] as const;
export type BalanceSort = (typeof BALANCE_SORTS)[number];

export const trancheLabel: Record<(typeof TRANCHES)[number], string> = {
  '0_30': '0 à 30 jours',
  '31_90': '31 à 90 jours',
  '31_60': '31 à 60 jours',
  '61_90': '61 à 90 jours',
  over_90: 'Plus de 90 jours',
};

export const BUCKET_SHORT: Record<AgingBucket, string> = { '0_30': '0 à 30 j', '31_60': '31 à 60 j', '61_90': '61 à 90 j', over_90: 'Plus de 90 j' };

export interface BalanceFilters {
  term: string;
  field: SearchField;
  asOf: string | null;
  tranche: Tranche;
  mandantId: string;
  propertyId: string;
  minimumText: string;
  nextStep: NextStep | typeof NO_STEP | typeof ALL;
  noAccountOnly: boolean;
  sort: BalanceSort;
  direction: 'asc' | 'desc';
}

export const NO_FILTERS: BalanceFilters = {
  term: '',
  field: 'all',
  asOf: null,
  tranche: ALL,
  mandantId: ALL,
  propertyId: ALL,
  minimumText: '',
  nextStep: ALL,
  noAccountOnly: false,
  sort: 'total',
  direction: 'desc',
};

export const inTranche = (row: AgedBalanceRow, tranche: Tranche): boolean => {
  if (tranche === ALL) return true;
  const buckets: readonly AgingBucket[] = tranche === '31_90' ? ['31_60', '61_90'] : [tranche];
  return buckets.some((bucket) => row.buckets[bucket].amount > 0);
};

const searched = (row: AgedBalanceRow, field: SearchField): (string | null | undefined)[] => {
  const tenant = [row.name, row.leaseReference];
  const property = [row.unit?.reference, row.unit?.propertyName, row.unit?.address.line1, row.unit?.address.city];
  const mandant = [row.mandant?.name];
  if (field === 'tenant') return tenant;
  if (field === 'property') return property;
  return field === 'mandant' ? mandant : [...tenant, ...property, ...mandant];
};

export const minimumOf = (rows: readonly AgedBalanceRow[], filters: BalanceFilters): Minimum => parseMinimum(filters.minimumText, rows[0]?.outstanding.currency ?? 'EUR');

export function filterBalance(rows: readonly AgedBalanceRow[], filters: BalanceFilters): AgedBalanceRow[] {
  const minimum = minimumOf(rows, filters);
  const needle = normalizeSearchText(filters.term.trim());
  return rows.filter(
    (row) =>
      (needle === '' || searched(row, filters.field).some((text) => !!text && normalizeSearchText(text).includes(needle))) &&
      inTranche(row, filters.tranche) &&
      (filters.mandantId === ALL || (filters.mandantId === NO_MANDANT ? row.mandant === null : row.mandant?.partyId === filters.mandantId)) &&
      (filters.propertyId === ALL || row.unit?.propertyId === filters.propertyId) &&
      (filters.nextStep === ALL || (filters.nextStep === NO_STEP ? row.nextStep === null : row.nextStep === filters.nextStep)) &&
      (!filters.noAccountOnly || !row.hasAccount) &&
      atLeast(minimum, row.outstanding.amount),
  );
}

export function sortBalance(rows: readonly AgedBalanceRow[], sort: BalanceSort, direction: 'asc' | 'desc'): AgedBalanceRow[] {
  const sign = direction === 'asc' ? 1 : -1;
  const compare = (a: AgedBalanceRow, b: AgedBalanceRow): number => {
    if (sort === 'tenant') return (a.name ?? '').localeCompare(b.name ?? '', 'fr');
    if (sort === 'payment') return (a.lastPaymentOn ?? '').localeCompare(b.lastPaymentOn ?? '');
    return a.outstanding.amount - b.outstanding.amount;
  };
  return [...rows].sort((a, b) => sign * compare(a, b) || a.leaseReference.localeCompare(b.leaseReference));
}

export interface BalanceSums {
  total: Money;
  notDue: Money;
  buckets: Record<AgingBucket, Money>;
}

export function sumRows(rows: readonly AgedBalanceRow[]): BalanceSums {
  const currency = rows[0]?.outstanding.currency ?? 'EUR';
  const sum = (amount: (row: AgedBalanceRow) => number): Money => ({ amount: rows.reduce((total, row) => total + amount(row), 0), currency });
  return {
    total: sum((row) => row.outstanding.amount),
    notDue: sum((row) => row.notDue.amount),
    buckets: {
      '0_30': sum((row) => row.buckets['0_30'].amount),
      '31_60': sum((row) => row.buckets['31_60'].amount),
      '61_90': sum((row) => row.buckets['61_90'].amount),
      over_90: sum((row) => row.buckets.over_90.amount),
    },
  };
}

export interface BalanceGroup extends BalanceSums {
  key: string;
  label: string | null;
  rows: AgedBalanceRow[];
}

const groupOf = (row: AgedBalanceRow, by: GroupBy): { key: string; label: string } | null => {
  if (by === 'mandant') return row.mandant === null ? null : { key: row.mandant.partyId, label: row.mandant.name ?? 'Mandant inconnu' };
  if (by === 'property') return row.unit === null ? null : { key: row.unit.propertyId, label: row.unit.propertyName };
  return null;
};

const MISSING_LABEL: Record<GroupBy, string> = { tenant: '', mandant: 'Sans mandant', property: 'Sans immeuble' };

export function groupRows(rows: readonly AgedBalanceRow[], by: GroupBy): BalanceGroup[] {
  if (by === 'tenant') return rows.length === 0 ? [] : [{ key: 'all', label: null, rows: [...rows], ...sumRows(rows) }];
  const groups = new Map<string, { label: string; rows: AgedBalanceRow[] }>();
  for (const row of rows) {
    const found = groupOf(row, by) ?? { key: NO_GROUP, label: MISSING_LABEL[by] };
    const group = groups.get(found.key) ?? { label: found.label, rows: [] };
    group.rows.push(row);
    groups.set(found.key, group);
  }
  return [...groups.entries()]
    .map(([key, group]): BalanceGroup => ({ key, label: group.label, rows: group.rows, ...sumRows(group.rows) }))
    .sort((a, b) => Number(a.key === NO_GROUP) - Number(b.key === NO_GROUP) || b.total.amount - a.total.amount || a.key.localeCompare(b.key));
}

export function groupCount(rows: readonly AgedBalanceRow[], by: GroupBy): number {
  return by === 'tenant' ? new Set(rows.map((row) => row.partyId)).size : groupRows(rows, by).length;
}

export const share = (part: number, whole: number): number => (whole <= 0 ? 0 : Math.round((part / whole) * 100));

export const followUpText = (row: AgedBalanceRow, asOf: string): string => {
  if (row.reminders.lastOn === asOf) return 'Relance envoyée';
  return row.nextStep === null ? '' : nextStepLabel[row.nextStep];
};

export interface Choice {
  value: string;
  label: string;
}

const byLabel = (a: Choice, b: Choice): number => a.label.localeCompare(b.label, 'fr');

export function mandantChoices(rows: readonly AgedBalanceRow[]): Choice[] {
  const known = new Map<string, string>();
  for (const row of rows) if (row.mandant) known.set(row.mandant.partyId, row.mandant.name ?? 'Mandant inconnu');
  const choices = [...known.entries()].map(([value, label]) => ({ value, label })).sort(byLabel);
  return rows.some((row) => row.mandant === null) ? [...choices, { value: NO_MANDANT, label: 'Sans mandant' }] : choices;
}

export function propertyChoices(rows: readonly AgedBalanceRow[]): Choice[] {
  const known = new Map<string, string>();
  for (const row of rows) if (row.unit) known.set(row.unit.propertyId, row.unit.propertyName);
  return [...known.entries()].map(([value, label]) => ({ value, label })).sort(byLabel);
}

export function toSavedBalance(filters: BalanceFilters, by: GroupBy): SavedViewFilters {
  const saved: Record<string, string | boolean | null> = {
    tab: by,
    q: filters.term.trim() || null,
    in: filters.field,
    as_of: filters.asOf,
    tranche: filters.tranche,
    mandant: filters.mandantId,
    property: filters.propertyId,
    minimum: filters.minimumText.trim() || null,
    next_step: filters.nextStep,
    no_account: filters.noAccountOnly,
    sort: filters.sort,
    direction: filters.direction,
  };
  return Object.fromEntries(Object.entries(saved).filter((entry): entry is [string, string | boolean] => entry[1] !== null));
}

export function fromSavedBalance(saved: SavedViewFilters): { by: GroupBy; filters: BalanceFilters } {
  const text = (key: string): string => {
    const value = saved[key];
    return typeof value === 'string' ? value : '';
  };
  const oneOf = <T extends string>(key: string, allowed: readonly T[]): T | null => allowed.find((candidate) => candidate === saved[key]) ?? null;
  const asOf = text('as_of');
  return {
    by: oneOf('tab', GROUPS) ?? 'tenant',
    filters: {
      term: text('q').slice(0, 100),
      field: oneOf('in', SEARCH_FIELDS) ?? 'all',
      asOf: /^\d{4}-\d{2}-\d{2}$/.test(asOf) ? asOf : null,
      tranche: oneOf('tranche', TRANCHES) ?? ALL,
      mandantId: text('mandant') || ALL,
      propertyId: text('property') || ALL,
      minimumText: text('minimum').slice(0, 20),
      nextStep: oneOf('next_step', [...NEXT_STEPS, NO_STEP]) ?? ALL,
      noAccountOnly: saved.no_account === true,
      sort: oneOf('sort', BALANCE_SORTS) ?? NO_FILTERS.sort,
      direction: oneOf('direction', ['asc', 'desc']) ?? NO_FILTERS.direction,
    },
  };
}

export const isBalanceFiltered = (filters: BalanceFilters): boolean =>
  filters.term.trim() !== '' || filters.tranche !== ALL || filters.mandantId !== ALL || filters.propertyId !== ALL || filters.minimumText.trim() !== '' || filters.nextStep !== ALL || filters.noAccountOnly;
