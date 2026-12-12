import { normalizeSearchText } from '@eguardimmo/shell';
import { AGING_BUCKETS } from './model';
import type { AgedBalanceRow, AgingBucket, Money } from './model';

export type GroupBy = 'tenant' | 'mandant' | 'property';

export interface BalanceGroup {
  key: string;
  label: string | null;
  rows: AgedBalanceRow[];
  total: Money;
  buckets: Record<AgingBucket, Money>;
}

export const GROUP_OPTIONS: readonly { value: GroupBy; label: string }[] = [
  { value: 'tenant', label: 'Par locataire' },
  { value: 'mandant', label: 'Par mandant' },
  { value: 'property', label: 'Par immeuble' },
];

const NO_GROUP = '__none__';

export function filterRows(rows: readonly AgedBalanceRow[], term: string): AgedBalanceRow[] {
  const needle = normalizeSearchText(term.trim());
  if (needle === '') return [...rows];
  return rows.filter((row) =>
    [row.name, row.leaseReference, row.unit?.reference, row.unit?.propertyName, row.mandant?.name].some((text) => text !== null && text !== undefined && normalizeSearchText(text).includes(needle)),
  );
}

export function sumRows(rows: readonly AgedBalanceRow[]): { total: Money; buckets: Record<AgingBucket, Money> } {
  const currency = rows[0]?.outstanding.currency ?? 'EUR';
  const buckets = Object.fromEntries(AGING_BUCKETS.map((bucket) => [bucket, { amount: 0, currency }])) as Record<AgingBucket, Money>;
  let amount = 0;
  for (const row of rows) {
    amount += row.outstanding.amount;
    for (const bucket of AGING_BUCKETS) buckets[bucket] = { currency, amount: buckets[bucket].amount + row.buckets[bucket].amount };
  }
  return { total: { amount, currency }, buckets };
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

export const share = (part: number, whole: number): number => (whole <= 0 ? 0 : Math.round((part / whole) * 100));
