import type { SavedViewFilters } from '@eguardimmo/shell';
import { savedChoice, savedText } from '../../overview/saved';
import { EXPENSE_SETTLEMENTS } from '../model';
import type { ExpenseSettlement } from '../model';
import type { ExpenseOverviewQuery } from './schemas';

export const EXPENSE_TABS = ['all', 'to_approve', 'to_pay', 'paid'] as const;
export const EXPENSE_FIELDS = ['all', 'supplier', 'property', 'category'] as const;
export const EXPENSE_SORTS = ['date', 'supplier', 'amount'] as const;

export type ExpenseTab = (typeof EXPENSE_TABS)[number];
export type ExpenseSort = (typeof EXPENSE_SORTS)[number];

export interface ExpenseFilterState {
  tab: ExpenseTab;
  q: string;
  in: (typeof EXPENSE_FIELDS)[number];
  from: string;
  to: string;
  category: string;
  property: string;
  mandant: string;
  supplier: string;
  settlement: '' | ExpenseSettlement;
  sort: ExpenseSort;
  direction: 'asc' | 'desc';
}

export const DEFAULT_EXPENSE_FILTERS: ExpenseFilterState = {
  tab: 'all',
  q: '',
  in: 'all',
  from: '',
  to: '',
  category: '',
  property: '',
  mandant: '',
  supplier: '',
  settlement: '',
  sort: 'date',
  direction: 'desc',
};

const DAY = /^\d{4}-\d{2}-\d{2}$/;
const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

const matching = (saved: SavedViewFilters, key: string, pattern: RegExp): string => {
  const value = savedText(saved, key);
  return pattern.test(value) ? value : '';
};

export const fromSavedExpenseFilters = (saved: SavedViewFilters): ExpenseFilterState => ({
  tab: savedChoice(saved, 'tab', EXPENSE_TABS, 'all'),
  q: savedText(saved, 'q'),
  in: savedChoice(saved, 'in', EXPENSE_FIELDS, 'all'),
  from: matching(saved, 'from', DAY),
  to: matching(saved, 'to', DAY),
  category: matching(saved, 'category', UUID),
  property: matching(saved, 'property', UUID),
  mandant: matching(saved, 'mandant', UUID),
  supplier: matching(saved, 'supplier', UUID),
  settlement: savedChoice(saved, 'settlement', ['', ...EXPENSE_SETTLEMENTS], ''),
  sort: savedChoice(saved, 'sort', EXPENSE_SORTS, 'date'),
  direction: savedChoice(saved, 'direction', ['asc', 'desc'], 'desc'),
});

export const invertedRange = (filters: ExpenseFilterState): boolean => filters.from !== '' && filters.to !== '' && filters.to < filters.from;

export const toExpenseQuery = (filters: ExpenseFilterState, page: number, perPage: number): ExpenseOverviewQuery => ({
  tab: filters.tab,
  q: filters.q.trim() === '' ? undefined : filters.q.trim().slice(0, 100),
  in: filters.q.trim() === '' || filters.in === 'all' ? undefined : filters.in,
  from: filters.from || undefined,
  to: invertedRange(filters) ? undefined : filters.to || undefined,
  category: filters.category || undefined,
  property: filters.property || undefined,
  mandant: filters.mandant || undefined,
  supplier: filters.supplier || undefined,
  settlement: filters.settlement || undefined,
  sort: filters.sort,
  direction: filters.direction,
  page,
  per_page: perPage,
});
