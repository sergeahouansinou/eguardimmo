import { atLeast } from './minimum';
import type { Minimum } from './minimum';
import type { AgeBucket, UnpaidItem } from './model';

export const ALL_AGES = 'toutes';
export type AgeFilter = AgeBucket | typeof ALL_AGES;

export const AGE_OPTIONS: readonly { value: AgeFilter; label: string }[] = [
  { value: ALL_AGES, label: 'Toutes les anciennetés' },
  { value: '0_30', label: '0 à 30 jours' },
  { value: '31_90', label: '31 à 90 jours' },
  { value: 'over_90', label: 'Plus de 90 jours' },
];

export const isAgeFilter = (value: string): value is AgeFilter => AGE_OPTIONS.some((option) => option.value === value);

export function ageBucketOf(days: number): AgeBucket {
  if (days <= 30) return '0_30';
  if (days <= 90) return '31_90';
  return 'over_90';
}

export function filterUnpaid(rows: readonly UnpaidItem[], age: AgeFilter, minimum: Minimum): UnpaidItem[] {
  return rows.filter((row) => (age === ALL_AGES || ageBucketOf(row.daysOverdue) === age) && atLeast(minimum, row.outstanding.amount));
}
