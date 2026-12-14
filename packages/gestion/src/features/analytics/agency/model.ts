import { monthOf, shiftMonth } from '../period';
import type { AgencyMandantRow } from './schemas';

export const PRESETS = [
  { value: 'last3', label: '3 derniers mois' },
  { value: 'last6', label: '6 derniers mois' },
  { value: 'last12', label: '12 derniers mois' },
  { value: 'year', label: 'Année en cours' },
  { value: 'previousYear', label: 'Année précédente' },
] as const;
export type Preset = (typeof PRESETS)[number]['value'];
export const DEFAULT_PRESET: Preset = 'last12';

const ROLLING = { last3: 3, last6: 6, last12: 12 } as const;

export function presetPeriod(preset: Preset, today: string): { from: string; to: string } {
  const year = Number(today.slice(0, 4));
  if (preset === 'year') return { from: `${String(year)}-01-01`, to: today };
  if (preset === 'previousYear') return { from: `${String(year - 1)}-01-01`, to: `${String(year - 1)}-12-31` };
  return { from: `${shiftMonth(monthOf(today), 1 - ROLLING[preset])}-01`, to: today };
}

export type SortKey = 'name' | 'revenue' | 'expenses' | 'net';
export interface Sort {
  key: SortKey;
  direction: 'asc' | 'desc';
}

export function sortRows(rows: readonly AgencyMandantRow[], sort: Sort): AgencyMandantRow[] {
  const way = sort.direction === 'asc' ? 1 : -1;
  return [...rows].sort((a, b) => {
    const order = sort.key === 'name' ? (a.name ?? '').localeCompare(b.name ?? '', 'fr') : a[sort.key].amount - b[sort.key].amount;
    return order * way;
  });
}

export const percentLabel = (bp: number, options: { signed?: boolean } = {}): string =>
  `${new Intl.NumberFormat('fr-FR', { maximumFractionDigits: 1, signDisplay: options.signed ? 'exceptZero' : 'auto' }).format(bp / 100)} %`;
