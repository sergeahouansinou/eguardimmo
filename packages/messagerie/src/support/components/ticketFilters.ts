import { fold } from '../../lib/text';
import { formatDate } from '../../lib/dates';
import { SUPPORT_CATEGORIES } from '../model';
import type { SupportCategory, SupportTicketStatus, SupportTicketSummary } from '../model';

export type TableTab = 'open' | 'closed';
export type CategoryFilter = SupportCategory | 'all';
export type StatusFilter = SupportTicketStatus | 'all';
export type SearchField = 'all' | 'subject' | 'reference';
export type SortKey = 'subject' | 'created';

export interface TableFilters {
  tab: TableTab;
  query: string;
  searchIn: SearchField;
  category: CategoryFilter;
  status: StatusFilter;
  unread: boolean;
}

export interface TableSort {
  key: SortKey;
  direction: 'asc' | 'desc';
}

export const INITIAL_FILTERS: TableFilters = { tab: 'open', query: '', searchIn: 'all', category: 'all', status: 'all', unread: false };

export const INITIAL_SORT: TableSort = { key: 'created', direction: 'desc' };

export const SEARCH_FIELDS: readonly { value: SearchField; label: string }[] = [
  { value: 'all', label: 'Tout' },
  { value: 'subject', label: 'Sujet' },
  { value: 'reference', label: 'Référence' },
];

const STATUSES_BY_TAB: Record<TableTab, readonly SupportTicketStatus[]> = {
  open: ['open', 'waiting'],
  closed: ['resolved'],
};

export const statusesForTab = (tab: TableTab): readonly SupportTicketStatus[] => STATUSES_BY_TAB[tab];

export const parseTab = (value: unknown): TableTab => (value === 'closed' ? 'closed' : 'open');

export const parseSearchField = (value: unknown): SearchField => SEARCH_FIELDS.find((field) => field.value === value)?.value ?? 'all';

export function parseCategory(value: unknown): CategoryFilter {
  return SUPPORT_CATEGORIES.find((category) => category === value) ?? 'all';
}

export function parseStatus(tab: TableTab, value: unknown): StatusFilter {
  return STATUSES_BY_TAB[tab].find((status) => status === value) ?? 'all';
}

export function readFilters(saved: Readonly<Record<string, unknown>>): TableFilters {
  const tab = parseTab(saved.tab);
  return {
    tab,
    query: typeof saved.query === 'string' ? saved.query : '',
    searchIn: parseSearchField(saved.searchIn),
    category: parseCategory(saved.category),
    status: parseStatus(tab, saved.status),
    unread: saved.unread === true,
  };
}

export const inTab = (ticket: SupportTicketSummary, tab: TableTab): boolean => (tab === 'closed') === (ticket.status === 'resolved');

function matches(ticket: SupportTicketSummary, needle: string, field: SearchField): boolean {
  const haystack = field === 'subject' ? ticket.subject : field === 'reference' ? ticket.reference : `${ticket.subject} ${ticket.reference}`;
  return fold(haystack).includes(needle);
}

export function filterTickets(
  tickets: readonly SupportTicketSummary[],
  { tab, query, searchIn, category, status, unread }: TableFilters,
  unreadOf: (ticket: SupportTicketSummary) => boolean,
): SupportTicketSummary[] {
  const needle = fold(query.trim());
  return tickets.filter(
    (ticket) =>
      inTab(ticket, tab) &&
      (!unread || unreadOf(ticket)) &&
      (category === 'all' || ticket.category === category) &&
      (status === 'all' || ticket.status === status) &&
      (needle === '' || matches(ticket, needle, searchIn)),
  );
}

export function sortTickets(tickets: readonly SupportTicketSummary[], { key, direction }: TableSort): SupportTicketSummary[] {
  const sign = direction === 'asc' ? 1 : -1;
  return [...tickets].sort(
    (a, b) => sign * (key === 'subject' ? a.subject.localeCompare(b.subject, 'fr') : Date.parse(a.createdAt) - Date.parse(b.createdAt)),
  );
}

const shortDate = (iso: string): string => formatDate(iso).slice(0, 5);

export function lastExchangeLabel(ticket: SupportTicketSummary): string {
  const day = shortDate(ticket.updatedAt);
  if (ticket.status === 'resolved') return `clôturée le ${day}`;
  if (ticket.status === 'waiting') return `Réponse du support le ${day}`;
  return `vous, le ${day}`;
}

export function resultsLabel(count: number): string {
  return `${String(count)} ${count < 2 ? 'résultat' : 'résultats'}`;
}
