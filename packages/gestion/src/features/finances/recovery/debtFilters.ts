import type { SavedViewFilters } from '@eguardimmo/shell';
import { formatAmountInput, parseAmount } from '../../../format/money';
import type { Currency } from '../../../format/money';
import { DEBT_SORTS, DEBT_TABS, LAST_REMINDERS, NEXT_STEPS, SEARCH_FIELDS } from './debtModel';
import type { DebtQuery, DebtSort, DebtTab, LastReminder, NextStep, SearchField } from './debtModel';

export interface DebtFilterState {
  tab: DebtTab;
  term: string;
  field: SearchField;
  ageMin: string;
  ageMax: string;
  amountMin: string;
  amountMax: string;
  property: string | null;
  mandant: string | null;
  lastReminder: LastReminder | null;
  nextStep: NextStep | null;
  sort: DebtSort;
  direction: 'asc' | 'desc';
}

export const DEFAULT_DEBT_FILTERS: DebtFilterState = {
  tab: 'current',
  term: '',
  field: 'all',
  ageMin: '',
  ageMax: '',
  amountMin: '',
  amountMax: '',
  property: null,
  mandant: null,
  lastReminder: null,
  nextStep: null,
  sort: 'days_overdue',
  direction: 'desc',
};

export const defaultDirection = (sort: DebtSort): 'asc' | 'desc' => (sort === 'tenant' || sort === 'due_date' ? 'asc' : 'desc');

export const clearedFilters = (state: DebtFilterState): DebtFilterState => ({ ...DEFAULT_DEBT_FILTERS, tab: state.tab, sort: state.sort, direction: state.direction });

export function parseDays(text: string): number | undefined {
  const value = text.trim();
  return /^\d{1,5}$/.test(value) && Number(value) <= 36500 ? Number(value) : undefined;
}

const parseOptionalAmount = (text: string, currency: Currency): number | undefined => (text.trim() === '' ? undefined : (parseAmount(text, currency) ?? undefined));

export function toDebtQuery(state: DebtFilterState, currency: Currency, page: number, perPage: number): DebtQuery {
  const term = state.term.trim().slice(0, 100);
  const ageMin = parseDays(state.ageMin);
  const ageMax = parseDays(state.ageMax);
  const amountMin = parseOptionalAmount(state.amountMin, currency);
  const amountMax = parseOptionalAmount(state.amountMax, currency);
  return {
    tab: state.tab,
    ...(term === '' ? {} : { q: term, in: state.field }),
    ...(ageMin === undefined ? {} : { ageMin }),
    ...(ageMax === undefined ? {} : { ageMax }),
    ...(amountMin === undefined ? {} : { amountMin }),
    ...(amountMax === undefined ? {} : { amountMax }),
    ...(state.property === null ? {} : { property: state.property }),
    ...(state.mandant === null ? {} : { mandant: state.mandant }),
    ...(state.lastReminder === null ? {} : { lastReminder: state.lastReminder }),
    ...(state.nextStep === null ? {} : { nextStep: state.nextStep }),
    sort: state.sort,
    direction: state.direction,
    page,
    perPage,
  };
}

export function toSavedFilters(state: DebtFilterState, currency: Currency): SavedViewFilters {
  const query = toDebtQuery(state, currency, 1, 1);
  const saved: Record<string, string | number | undefined> = {
    tab: query.tab,
    q: query.q,
    in: query.in,
    age_min: query.ageMin,
    age_max: query.ageMax,
    amount_min: query.amountMin,
    amount_max: query.amountMax,
    property: query.property,
    mandant: query.mandant,
    last_reminder: query.lastReminder,
    next_step: query.nextStep,
    sort: query.sort,
    direction: query.direction,
  };
  return Object.fromEntries(Object.entries(saved).filter((entry): entry is [string, string | number] => entry[1] !== undefined));
}

export function fromSavedFilters(saved: SavedViewFilters, currency: Currency): DebtFilterState {
  const text = (key: string): string => {
    const value = saved[key];
    return typeof value === 'string' ? value : '';
  };
  const integer = (key: string): number | null => {
    const value = saved[key];
    return typeof value === 'number' && Number.isSafeInteger(value) && value >= 0 ? value : null;
  };
  const oneOf = <T extends string>(key: string, allowed: readonly T[]): T | null => allowed.find((candidate) => candidate === saved[key]) ?? null;
  const sort = oneOf('sort', DEBT_SORTS) ?? DEFAULT_DEBT_FILTERS.sort;
  const amount = (key: string): string => {
    const value = integer(key);
    return value === null ? '' : formatAmountInput(value, currency);
  };
  return {
    tab: oneOf('tab', DEBT_TABS) ?? DEFAULT_DEBT_FILTERS.tab,
    term: text('q').slice(0, 100),
    field: oneOf('in', SEARCH_FIELDS) ?? 'all',
    ageMin: String(integer('age_min') ?? ''),
    ageMax: String(integer('age_max') ?? ''),
    amountMin: amount('amount_min'),
    amountMax: amount('amount_max'),
    property: text('property') || null,
    mandant: text('mandant') || null,
    lastReminder: oneOf('last_reminder', LAST_REMINDERS),
    nextStep: oneOf('next_step', NEXT_STEPS),
    sort,
    direction: oneOf('direction', ['asc', 'desc']) ?? defaultDirection(sort),
  };
}
