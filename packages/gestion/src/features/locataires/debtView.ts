import { parseAmount } from '../../format/money';
import type { Currency } from '../../format/money';
import { addMonths, daysBetween } from './kit/dates';
import type { Tenant } from './schemas';

export interface DebtLine {
  amount: number;
  currency: Currency;
  days: number | null;
}

export interface DebtInput {
  balanceOff: boolean;
  debt: { amount: number; currency: Currency } | null;
  daysOverdue: number | undefined;
  fallbackSince?: string | null;
}

const daysSince = (since: string | null | undefined, today: string): number | null =>
  since ? Math.max(0, daysBetween(since, today)) : null;

export function debtLineOf(tenant: Tenant, input: DebtInput, today: string): DebtLine | null {
  if (input.balanceOff) {
    if (!input.debt || input.debt.amount <= 0) return null;
    return { amount: input.debt.amount, currency: input.debt.currency, days: input.daysOverdue ?? daysSince(input.fallbackSince, today) };
  }
  if (tenant.balance >= 0) return null;
  return { amount: -tenant.balance, currency: 'EUR', days: daysSince(tenant.lateSince ?? input.fallbackSince, today) };
}

export interface DebtSummary {
  count: number;
  total: { amount: number; currency: Currency } | null;
  oldestDays: number | null;
}

export function summarizeDebts(lines: readonly DebtLine[]): DebtSummary {
  const [first] = lines;
  const single = first !== undefined && lines.every((line) => line.currency === first.currency);
  const known = lines.flatMap((line) => (line.days === null ? [] : [line.days]));
  return {
    count: lines.length,
    total: single ? { amount: lines.reduce((sum, line) => sum + line.amount, 0), currency: first.currency } : null,
    oldestDays: known.length === 0 ? null : Math.max(...known),
  };
}

export const AGE_FILTERS = [
  { value: '0_30', label: '0 à 30 jours', from: 0, to: 30 },
  { value: '31_60', label: '31 à 60 jours', from: 31, to: 60 },
  { value: '61_90', label: '61 à 90 jours', from: 61, to: 90 },
  { value: 'over_90', label: 'Plus de 90 jours', from: 91, to: Number.POSITIVE_INFINITY },
] as const;

export function matchesAge(line: DebtLine | null, key: string): boolean {
  const bucket = AGE_FILTERS.find((entry) => entry.value === key);
  const days = line?.days ?? null;
  if (!bucket || days === null) return false;
  return days >= bucket.from && days <= bucket.to;
}

export const TENURE_FILTERS = [
  { value: 'under_1y', label: 'Depuis moins d’un an' },
  { value: '1_3y', label: 'Depuis 1 à 3 ans' },
  { value: 'over_3y', label: 'Depuis plus de 3 ans' },
] as const;

export function matchesTenure(since: string, today: string, key: string): boolean {
  if (since === '') return false;
  const oneYear = addMonths(today, -12);
  const threeYears = addMonths(today, -36);
  if (key === 'under_1y') return since > oneYear;
  if (key === '1_3y') return since <= oneYear && since > threeYears;
  if (key === 'over_3y') return since <= threeYears;
  return false;
}

export const isAmountText = (text: string): boolean => text.trim() === '' || parseAmount(text, 'EUR') !== null;

export function matchesAmount(line: DebtLine | null, min: string, max: string): boolean {
  const low = min.trim() === '' ? null : parseAmount(min, line?.currency ?? 'EUR');
  const high = max.trim() === '' ? null : parseAmount(max, line?.currency ?? 'EUR');
  if (low === null && high === null) return true;
  if (!line) return false;
  return (low === null || line.amount >= low) && (high === null || line.amount <= high);
}
