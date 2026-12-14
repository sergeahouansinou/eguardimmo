'use client';

import { Ellipsis, ExternalLink } from 'lucide-react';
import { useState } from 'react';
import type { MouseEvent, ReactNode } from 'react';
import {
  Badge,
  ColumnsMenu,
  FilterBar,
  FilterButton,
  FilterOptions,
  FilterTokens,
  IconButton,
  ListCard,
  ListFooter,
  ListSearch,
  ListTabs,
  Menu,
  MenuContent,
  MenuItem,
  MenuTrigger,
  SortHeaderCell,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeaderCell,
  TableRow,
  Tooltip,
  cx,
} from '@eguardimmo/ui';
import { EmptyBlock } from '../../components/parts';
import { formatDate } from '../../lib/dates';
import { boardStatusLabel, categoryLabel } from '../copy';
import { useSupportConfig } from '../context';
import { SUPPORT_CATEGORIES } from '../model';
import type { SupportTicketSummary } from '../model';
import { isTicketUnread } from '../unread';
import { statusTone } from './TicketRow';
import {
  INITIAL_FILTERS,
  INITIAL_SORT,
  SEARCH_FIELDS,
  filterTickets,
  inTab,
  lastExchangeLabel,
  parseCategory,
  parseSearchField,
  parseStatus,
  parseTab,
  readFilters,
  resultsLabel,
  sortTickets,
  statusesForTab,
} from './ticketFilters';
import type { SortKey, TableFilters, TableTab } from './ticketFilters';

export type TicketViewsSlot = (filters: Readonly<Record<string, string | boolean>>, apply: (filters: Readonly<Record<string, unknown>>) => void) => ReactNode;

const EMPTY: Record<TableTab, { title: string; hint?: string }> = {
  open: { title: 'Aucune demande ouverte', hint: 'Vos demandes au support apparaîtront ici avec leur état.' },
  closed: { title: 'Aucune demande clôturée' },
};

const COLUMNS = [
  { value: 'subject', label: 'Sujet', locked: true },
  { value: 'category', label: 'Catégorie' },
  { value: 'created', label: 'Créée le' },
  { value: 'exchange', label: 'Dernier échange' },
  { value: 'status', label: 'État' },
];

const rowClass =
  'cursor-pointer max-sm:grid max-sm:grid-cols-[minmax(0,1fr)_auto] max-sm:gap-x-3 max-sm:gap-y-0.5 max-sm:border-b max-sm:p-3';
const cellClass = 'align-middle max-sm:col-span-full max-sm:flex max-sm:h-auto max-sm:items-center max-sm:gap-2 max-sm:p-0 max-sm:text-left';
const labelled = 'max-sm:before:w-28 max-sm:before:shrink-0 max-sm:before:text-caption max-sm:before:font-medium max-sm:before:text-fg-subtle max-sm:before:content-[attr(data-label)]';

function TicketTableRow({ ticket, unread, visible }: { ticket: SupportTicketSummary; unread: boolean; visible: readonly string[] }) {
  const { Link, routes, navigate } = useSupportConfig();
  const href = routes.ticket(ticket.id);
  const open = (event: MouseEvent<HTMLTableRowElement>) => {
    const { target } = event;
    if (!(target instanceof Element) || !event.currentTarget.contains(target) || target.closest('a, button')) return;
    navigate(href);
  };
  return (
    <TableRow className={rowClass} onClick={open}>
      <th scope="row" className={cx(cellClass, 'px-2 text-left text-body font-medium text-fg max-sm:col-span-1 max-sm:row-start-1 max-sm:block')}>
        <Link
          href={href}
          className={cx(
            'inline-flex min-h-6 max-w-72 items-center gap-2 py-1 hover:underline max-sm:max-w-none',
            'focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus',
            unread && 'font-semibold',
          )}
        >
          {unread ? <span aria-hidden="true" className="size-2 shrink-0 rounded-full bg-action" /> : null}
          <span className="min-w-0 truncate">
            {unread ? <span className="sr-only">Réponse non lue, </span> : null}
            {ticket.subject}
          </span>
        </Link>
      </th>
      {visible.includes('category') ? (
        <TableCell data-label="Catégorie" className={cx(cellClass, labelled)}>
          {categoryLabel[ticket.category]}
        </TableCell>
      ) : null}
      {visible.includes('created') ? (
        <TableCell data-label="Créée le" className={cx(cellClass, labelled)}>
          <time dateTime={ticket.createdAt}>{formatDate(ticket.createdAt)}</time>
        </TableCell>
      ) : null}
      {visible.includes('exchange') ? (
        <TableCell data-label="Dernier échange" className={cx(cellClass, labelled)}>
          {lastExchangeLabel(ticket)}
        </TableCell>
      ) : null}
      {visible.includes('status') ? (
        <TableCell className={cx(cellClass, 'max-sm:col-span-1 max-sm:col-start-2 max-sm:row-start-1 max-sm:self-start')}>
          <Badge tone={statusTone[ticket.status]}>{boardStatusLabel[ticket.status]}</Badge>
        </TableCell>
      ) : null}
      <TableCell className={cx(cellClass, 'max-sm:justify-end')}>
        <Menu>
          <Tooltip content="Plus d’actions">
            <MenuTrigger asChild>
              <IconButton label={`Plus d’actions pour ${ticket.subject}`} icon={Ellipsis} />
            </MenuTrigger>
          </Tooltip>
          <MenuContent>
            <MenuItem icon={ExternalLink} onSelect={() => { navigate(href); }}>
              Ouvrir la demande
            </MenuItem>
          </MenuContent>
        </Menu>
      </TableCell>
    </TableRow>
  );
}

export function TicketTable({ tickets, savedViews }: { tickets: readonly SupportTicketSummary[]; savedViews?: TicketViewsSlot | undefined }) {
  const { seen } = useSupportConfig();
  const [filters, setFilters] = useState<TableFilters>(INITIAL_FILTERS);
  const [sort, setSort] = useState(INITIAL_SORT);
  const [visible, setVisible] = useState(() => COLUMNS.map((column) => column.value));
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(25);
  const unreadOf = (ticket: SupportTicketSummary) => isTicketUnread(ticket, seen);
  const items = sortTickets(filterTickets(tickets, filters, unreadOf), sort);
  const pageCount = Math.max(1, Math.ceil(items.length / pageSize));
  const current = Math.min(page, pageCount);
  const rows = items.slice((current - 1) * pageSize, current * pageSize);
  const first = items.length === 0 ? 0 : (current - 1) * pageSize + 1;
  const { tab, category, status, unread } = filters;
  const filtering = filters.query.trim() !== '' || category !== 'all' || status !== 'all' || unread;

  const patch = (changes: Partial<TableFilters>) => {
    setFilters((value) => ({ ...value, ...changes }));
    setPage(1);
  };
  const sortBy = (key: SortKey) => {
    setSort((value) => ({ key, direction: value.key === key && value.direction === 'asc' ? 'desc' : 'asc' }));
    setPage(1);
  };
  const directionOf = (key: SortKey) => (sort.key === key ? sort.direction : null);

  const tokens = [
    ...(category === 'all' ? [] : [{ id: 'category', label: 'Catégorie', value: categoryLabel[category], onRemove: () => { patch({ category: 'all' }); } }]),
    ...(status === 'all' ? [] : [{ id: 'status', label: 'État', value: boardStatusLabel[status], onRemove: () => { patch({ status: 'all' }); } }]),
    ...(unread ? [{ id: 'unread', label: 'Réponses', value: 'à lire', onRemove: () => { patch({ unread: false }); } }] : []),
  ];

  return (
    <ListCard aria-label="Liste">
      <ListTabs
        label="Filtrer les demandes"
        value={tab}
        onValueChange={(value) => { patch({ tab: parseTab(value), status: 'all' }); }}
        tabs={[
          { value: 'open', label: 'Ouvertes', count: tickets.filter((ticket) => inTab(ticket, 'open')).length },
          { value: 'closed', label: 'Clôturées', count: tickets.filter((ticket) => inTab(ticket, 'closed')).length },
        ]}
        end={savedViews?.({ ...filters }, (saved) => { setFilters(readFilters(saved)); setPage(1); })}
      >
        <FilterBar summary={resultsLabel(items.length)} end={<ColumnsMenu columns={COLUMNS} visible={visible} onChange={setVisible} />}>
          <ListSearch
            label="Sujet"
            placeholder="Sujet…"
            value={filters.query}
            onChange={(query) => { patch({ query }); }}
            fields={SEARCH_FIELDS}
            field={filters.searchIn}
            onFieldChange={(field) => { patch({ searchIn: parseSearchField(field) }); }}
          />
          <FilterButton label="Catégorie" {...(category === 'all' ? {} : { value: categoryLabel[category], onClear: () => { patch({ category: 'all' }); } })}>
            <FilterOptions
              label="Catégorie"
              single
              options={SUPPORT_CATEGORIES.map((value) => ({ value, label: categoryLabel[value] }))}
              selected={category === 'all' ? [] : [category]}
              onChange={(next) => { patch({ category: parseCategory(next.at(-1)) }); }}
            />
          </FilterButton>
          <FilterButton label="État" {...(status === 'all' ? {} : { value: boardStatusLabel[status], onClear: () => { patch({ status: 'all' }); } })}>
            <FilterOptions
              label="État"
              single
              options={statusesForTab(tab).map((value) => ({ value, label: boardStatusLabel[value] }))}
              selected={status === 'all' ? [] : [status]}
              onChange={(next) => { patch({ status: parseStatus(tab, next.at(-1)) }); }}
            />
          </FilterButton>
          <FilterButton label="Plus de filtres" {...(unread ? { count: 1, onClear: () => { patch({ unread: false }); } } : {})}>
            <FilterOptions
              label="Réponses du support"
              options={[{ value: 'unread', label: 'Réponses à lire', count: tickets.filter((ticket) => inTab(ticket, tab) && unreadOf(ticket)).length }]}
              selected={unread ? ['unread'] : []}
              onChange={(next) => { patch({ unread: next.includes('unread') }); }}
            />
          </FilterButton>
        </FilterBar>
        <FilterTokens tokens={tokens} onClearAll={() => { patch({ category: 'all', status: 'all', unread: false }); }} />
        {rows.length === 0 ? (
          <div className="p-4">
            <EmptyBlock
              title={filtering ? 'Aucune demande ne correspond à ces filtres' : EMPTY[tab].title}
              {...(filtering ? { hint: 'Modifiez la recherche ou les filtres.' } : EMPTY[tab].hint ? { hint: EMPTY[tab].hint } : {})}
            />
          </div>
        ) : (
          <Table density="list" aria-label="Mes demandes" scrollLabel="Mes demandes, défilement horizontal" className="max-sm:block">
            <TableHead className="max-sm:hidden">
              <TableRow>
                <SortHeaderCell sort={directionOf('subject')} onSort={() => { sortBy('subject'); }}>Sujet</SortHeaderCell>
                {visible.includes('category') ? <TableHeaderCell>Catégorie</TableHeaderCell> : null}
                {visible.includes('created') ? <SortHeaderCell sort={directionOf('created')} onSort={() => { sortBy('created'); }}>Créée le</SortHeaderCell> : null}
                {visible.includes('exchange') ? <TableHeaderCell>Dernier échange</TableHeaderCell> : null}
                {visible.includes('status') ? <TableHeaderCell>État</TableHeaderCell> : null}
                <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
              </TableRow>
            </TableHead>
            <TableBody className="max-sm:block">
              {rows.map((ticket) => (
                <TicketTableRow key={ticket.id} ticket={ticket} unread={unreadOf(ticket)} visible={visible} />
              ))}
            </TableBody>
          </Table>
        )}
        <ListFooter
          summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + rows.length - 1)} sur ${String(items.length)}`}
          pageSize={pageSize}
          onPageSizeChange={(size) => { setPageSize(size); setPage(1); }}
          page={current}
          hasPrevious={current > 1}
          hasNext={current < pageCount}
          onPrevious={() => { setPage(current - 1); }}
          onNext={() => { setPage(current + 1); }}
        />
      </ListTabs>
    </ListCard>
  );
}
