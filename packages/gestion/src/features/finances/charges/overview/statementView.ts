import type { SavedViewFilters } from '@eguardimmo/shell';
import type { BadgeTone } from '@eguardimmo/ui';
import { downloadCsv, toCsv } from '../../../locataires/kit/csv';
import { savedChoice, savedText } from '../../overview/saved';
import { moneyText } from '../labels';
import type { Money } from '../model';
import type { StatementOverviewQuery, StatementOverviewRow } from './schemas';

export const STATEMENT_TABS = ['all', 'draft', 'sent', 'settled'] as const;
export const STATEMENT_FIELDS = ['all', 'tenant', 'unit', 'property'] as const;
export const STATEMENT_SORTS = ['unit', 'tenant', 'provisions', 'actual', 'balance'] as const;

export type StatementTab = (typeof STATEMENT_TABS)[number];
export type StatementSort = (typeof STATEMENT_SORTS)[number];

export interface StatementFilterState {
  tab: StatementTab;
  year: string;
  q: string;
  in: (typeof STATEMENT_FIELDS)[number];
  property: string;
  mandant: string;
  sort: StatementSort;
  direction: 'asc' | 'desc';
}

export const DEFAULT_STATEMENT_FILTERS: StatementFilterState = { tab: 'all', year: '', q: '', in: 'all', property: '', mandant: '', sort: 'balance', direction: 'desc' };

const YEAR = /^20\d{2}$/;
const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

export const fromSavedStatementFilters = (saved: SavedViewFilters): StatementFilterState => {
  const matching = (key: string, pattern: RegExp) => (pattern.test(savedText(saved, key)) ? savedText(saved, key) : '');
  return {
    tab: savedChoice(saved, 'tab', STATEMENT_TABS, 'all'),
    year: matching('year', YEAR),
    q: savedText(saved, 'q'),
    in: savedChoice(saved, 'in', STATEMENT_FIELDS, 'all'),
    property: matching('property', UUID),
    mandant: matching('mandant', UUID),
    sort: savedChoice(saved, 'sort', STATEMENT_SORTS, 'balance'),
    direction: savedChoice(saved, 'direction', ['asc', 'desc'], 'desc'),
  };
};

export const toStatementQuery = (filters: StatementFilterState, page: number, perPage: number): StatementOverviewQuery => ({
  tab: filters.tab,
  year: filters.year || undefined,
  q: filters.q.trim() === '' ? undefined : filters.q.trim().slice(0, 100),
  in: filters.q.trim() === '' || filters.in === 'all' ? undefined : filters.in,
  property: filters.property || undefined,
  mandant: filters.mandant || undefined,
  sort: filters.sort,
  direction: filters.direction,
  page,
  per_page: perPage,
});

export const statementBadge = (row: StatementOverviewRow): { label: string; tone: BadgeTone } => {
  if (row.status === 'failed') return { label: 'À reprendre', tone: 'danger' };
  if (row.state === 'draft') return { label: 'Brouillon', tone: 'warning' };
  return row.state === 'sent' ? { label: 'Envoyé', tone: 'success' } : { label: 'Réglé', tone: 'neutral' };
};

export const balanceText = (balance: Money): string => {
  if (balance.amount === 0) return 'Soldé';
  const amount = moneyText({ ...balance, amount: Math.abs(balance.amount) });
  return `${balance.amount > 0 ? 'À réclamer' : 'À rembourser'} ${amount}`;
};

export const unitName = (row: StatementOverviewRow): string => row.unit?.reference ?? row.property.name ?? '—';
export const tenantName = (row: StatementOverviewRow): string => row.tenant?.name ?? 'Locataire non renseigné';

export function downloadStatementRows(rows: readonly StatementOverviewRow[], filename: string): void {
  const headers = ['Lot', 'Immeuble', 'Locataire', 'Mandant', 'Exercice', 'Provisions versées', 'Charges réelles', 'Solde', 'État', 'Numéro'];
  const lines = rows.map((row) => [
    row.unit?.reference ?? '',
    row.property.name ?? '',
    row.tenant?.name ?? '',
    row.mandant?.name ?? '',
    row.period.start.slice(0, 4),
    moneyText(row.provisions),
    moneyText(row.actual),
    balanceText(row.balance),
    statementBadge(row).label,
    row.number ?? '',
  ]);
  downloadCsv(filename, toCsv(headers, lines));
}
