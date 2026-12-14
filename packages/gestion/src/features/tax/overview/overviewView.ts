import type { SavedViewFilters } from '@eguardimmo/shell';
import type { BadgeTone } from '@eguardimmo/ui';
import { savedChoice, savedText } from '../../finances/overview/saved';
import type { MandantOverviewQuery, MandantOverviewRow } from './schemas';

export const MANDANT_TABS = ['all', 'to_check', 'sent'] as const;
export const MANDANT_STATES = ['to_generate', 'to_check', 'ready', 'sent', 'unsupported'] as const;
export const MANDANT_SORTS = ['mandant', 'gross', 'deductible', 'net'] as const;

export type MandantTab = (typeof MANDANT_TABS)[number];
export type MandantState = (typeof MANDANT_STATES)[number];
export type MandantSort = (typeof MANDANT_SORTS)[number];

export interface MandantFilterState {
  tab: MandantTab;
  year: string;
  q: string;
  state: '' | MandantState;
  sort: MandantSort;
  direction: 'asc' | 'desc';
}

export const DEFAULT_MANDANT_FILTERS: MandantFilterState = { tab: 'all', year: '', q: '', state: '', sort: 'mandant', direction: 'asc' };

export const mandantStateBadge: Record<MandantState, { label: string; tone: BadgeTone }> = {
  to_generate: { label: 'À générer', tone: 'neutral' },
  to_check: { label: 'À vérifier', tone: 'neutral' },
  ready: { label: 'Prêt', tone: 'neutral' },
  sent: { label: 'Envoyé', tone: 'success' },
  unsupported: { label: 'Non pris en charge', tone: 'neutral' },
};

export const fromSavedMandantFilters = (saved: SavedViewFilters): MandantFilterState => ({
  tab: savedChoice(saved, 'tab', MANDANT_TABS, 'all'),
  year: /^20\d{2}$/.test(savedText(saved, 'year')) ? savedText(saved, 'year') : '',
  q: savedText(saved, 'q'),
  state: savedChoice(saved, 'state', ['', ...MANDANT_STATES], ''),
  sort: savedChoice(saved, 'sort', MANDANT_SORTS, 'mandant'),
  direction: savedChoice(saved, 'direction', ['asc', 'desc'], 'asc'),
});

export const toMandantQuery = (filters: MandantFilterState, page: number, perPage: number): MandantOverviewQuery => ({
  tab: filters.tab,
  year: filters.year || undefined,
  q: filters.q.trim() === '' ? undefined : filters.q.trim().slice(0, 100),
  state: filters.state || undefined,
  sort: filters.sort,
  direction: filters.direction,
  page,
  per_page: perPage,
});

export const mandantName = (row: MandantOverviewRow): string => row.mandant.name ?? 'Mandant sans nom';

export const statementFilename = (year: number, row: MandantOverviewRow, extension: 'pdf' | 'csv'): string => {
  const slug = mandantName(row).normalize('NFD').replace(/\p{M}/gu, '').replace(/[^A-Za-z0-9]+/g, '-').replace(/^-|-$/g, '').toLowerCase();
  return `releve-fiscal-${String(year)}-${slug || 'mandant'}-${(row.statement?.id ?? row.mandant.id).slice(-8)}.${extension}`;
};
