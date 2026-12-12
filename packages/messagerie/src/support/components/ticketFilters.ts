import { fold } from '../../lib/text';
import { formatDate } from '../../lib/dates';
import { SUPPORT_CATEGORIES } from '../model';
import type { SupportCategory, SupportTicketStatus, SupportTicketSummary } from '../model';

export type TableTab = 'open' | 'unread' | 'closed';
export type CategoryFilter = SupportCategory | 'all';
export type StatusFilter = SupportTicketStatus | 'all';

export interface TableFilters {
  tab: TableTab;
  query: string;
  category: CategoryFilter;
  status: StatusFilter;
}

export const INITIAL_FILTERS: TableFilters = { tab: 'open', query: '', category: 'all', status: 'all' };

const STATUSES_BY_TAB: Record<TableTab, readonly SupportTicketStatus[]> = {
  open: ['open', 'waiting'],
  unread: ['waiting', 'resolved'],
  closed: ['resolved'],
};

export const statusesForTab = (tab: TableTab): readonly SupportTicketStatus[] => STATUSES_BY_TAB[tab];

export const parseTab = (value: string): TableTab => (value === 'unread' || value === 'closed' ? value : 'open');

export function parseCategory(value: string): CategoryFilter {
  return SUPPORT_CATEGORIES.find((category) => category === value) ?? 'all';
}

export function parseStatus(tab: TableTab, value: string): StatusFilter {
  return STATUSES_BY_TAB[tab].find((status) => status === value) ?? 'all';
}

function inTab(ticket: SupportTicketSummary, tab: TableTab, unread: boolean): boolean {
  if (tab === 'unread') return unread;
  return (tab === 'closed') === (ticket.status === 'resolved');
}

export function filterTickets(
  tickets: readonly SupportTicketSummary[],
  { tab, query, category, status }: TableFilters,
  unreadOf: (ticket: SupportTicketSummary) => boolean,
): SupportTicketSummary[] {
  const needle = fold(query.trim());
  return tickets.filter(
    (ticket) =>
      inTab(ticket, tab, unreadOf(ticket)) &&
      (category === 'all' || ticket.category === category) &&
      (status === 'all' || ticket.status === status) &&
      (needle === '' || fold(ticket.subject).includes(needle)),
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
