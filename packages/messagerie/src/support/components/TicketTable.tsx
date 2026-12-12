'use client';

import { Ellipsis, ExternalLink } from 'lucide-react';
import { useState } from 'react';
import type { MouseEvent } from 'react';
import {
  Badge,
  IconButton,
  Menu,
  MenuContent,
  MenuItem,
  MenuTrigger,
  Select,
  Tab,
  TabList,
  TabPanel,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeaderCell,
  TableRow,
  Tabs,
  TextField,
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
  filterTickets,
  lastExchangeLabel,
  parseCategory,
  parseStatus,
  parseTab,
  resultsLabel,
  statusesForTab,
} from './ticketFilters';
import type { TableFilters, TableTab } from './ticketFilters';

const EMPTY: Record<TableTab, { title: string; hint?: string }> = {
  open: { title: 'Aucune demande ouverte', hint: 'Vos demandes au support apparaîtront ici avec leur état.' },
  unread: { title: 'Aucune réponse à lire' },
  closed: { title: 'Aucune demande clôturée' },
};

const CATEGORY_OPTIONS = [
  { value: 'all', label: 'Toutes' },
  ...SUPPORT_CATEGORIES.map((category) => ({ value: category, label: categoryLabel[category] })),
];

const rowClass =
  'cursor-pointer hover:bg-muted max-sm:grid max-sm:grid-cols-[minmax(0,1fr)_auto] max-sm:gap-x-3 max-sm:gap-y-0.5 max-sm:rounded-md max-sm:border max-sm:border-line max-sm:bg-surface max-sm:p-3 max-sm:last:border-b';
const cellClass =
  'h-10 py-1.5 align-middle max-sm:col-span-full max-sm:flex max-sm:h-auto max-sm:items-center max-sm:gap-2 max-sm:p-0 max-sm:text-left';
const labelled = 'max-sm:before:w-28 max-sm:before:shrink-0 max-sm:before:text-caption max-sm:before:font-medium max-sm:before:text-fg-subtle max-sm:before:content-[attr(data-label)]';

function TicketTableRow({ ticket, unread }: { ticket: SupportTicketSummary; unread: boolean }) {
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
      <TableCell data-label="Catégorie" className={cx(cellClass, labelled, 'whitespace-nowrap')}>
        {categoryLabel[ticket.category]}
      </TableCell>
      <TableCell data-label="Créée le" className={cx(cellClass, labelled, 'whitespace-nowrap')}>
        <time dateTime={ticket.createdAt}>{formatDate(ticket.createdAt)}</time>
      </TableCell>
      <TableCell data-label="Dernier échange" className={cx(cellClass, labelled, 'whitespace-nowrap')}>
        {lastExchangeLabel(ticket)}
      </TableCell>
      <TableCell className={cx(cellClass, 'max-sm:col-span-1 max-sm:col-start-2 max-sm:row-start-1 max-sm:self-start')}>
        <Badge tone={statusTone[ticket.status]}>{boardStatusLabel[ticket.status]}</Badge>
      </TableCell>
      <TableCell className={cx(cellClass, 'max-sm:justify-end')}>
        <Menu>
          <MenuTrigger asChild>
            <IconButton label={`Plus d’actions pour ${ticket.subject}`} icon={Ellipsis} />
          </MenuTrigger>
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

export function TicketTable({ tickets }: { tickets: readonly SupportTicketSummary[] }) {
  const { seen } = useSupportConfig();
  const [filters, setFilters] = useState<TableFilters>(INITIAL_FILTERS);
  const unreadOf = (ticket: SupportTicketSummary) => isTicketUnread(ticket, seen);
  const items = filterTickets(tickets, filters, unreadOf);
  const { tab } = filters;
  const filtering = filters.query.trim() !== '' || filters.category !== 'all' || filters.status !== 'all';
  const statusOptions = [
    { value: 'all', label: 'Tous' },
    ...statusesForTab(tab).map((status) => ({ value: status, label: boardStatusLabel[status] })),
  ];
  const counts = {
    open: tickets.filter((ticket) => ticket.status !== 'resolved').length,
    unread: tickets.filter(unreadOf).length,
    closed: tickets.filter((ticket) => ticket.status === 'resolved').length,
  };

  return (
    <Tabs
      value={tab}
      defaultValue={tab}
      onValueChange={(value) => { setFilters({ ...filters, tab: parseTab(value), status: 'all' }); }}
    >
      <TabList aria-label="Filtrer les demandes">
        <Tab value="open" count={counts.open}>Ouvertes</Tab>
        <Tab value="unread" count={counts.unread}>Réponses à lire</Tab>
        <Tab value="closed" count={counts.closed}>Clôturées</Tab>
      </TabList>
      <TabPanel value={tab} className="flex min-w-0 flex-col gap-3">
        <div className="flex flex-wrap items-end gap-2">
          <div className="w-full sm:w-64">
            <TextField
              label="Sujet"
              type="search"
              placeholder="Ex. Export FEC, relevé bancaire"
              value={filters.query}
              onChange={(event) => { setFilters({ ...filters, query: event.target.value }); }}
            />
          </div>
          <Select
            label="Catégorie"
            placeholder="Toutes"
            className="w-full sm:w-44"
            options={CATEGORY_OPTIONS}
            value={filters.category}
            onValueChange={(value) => { setFilters({ ...filters, category: parseCategory(value) }); }}
          />
          <Select
            label="État"
            placeholder="Tous"
            className="w-full sm:w-44"
            options={statusOptions}
            value={filters.status}
            onValueChange={(value) => { setFilters({ ...filters, status: parseStatus(tab, value) }); }}
          />
          <p className="text-caption text-fg-subtle sm:ml-auto sm:pb-2" aria-live="polite">{resultsLabel(items.length)}</p>
        </div>
        {items.length === 0 ? (
          <EmptyBlock
            title={filtering ? 'Aucune demande ne correspond à ces filtres' : EMPTY[tab].title}
            {...(filtering ? { hint: 'Modifiez la recherche ou les filtres.' } : EMPTY[tab].hint ? { hint: EMPTY[tab].hint } : {})}
          />
        ) : (
          <div className="overflow-hidden rounded-lg border border-line bg-surface max-sm:border-0 max-sm:bg-transparent">
            <Table aria-label="Mes demandes" scrollLabel="Mes demandes, défilement horizontal" className="max-sm:block">
              <TableHead className="max-sm:hidden">
                <TableRow className="cursor-default">
                  <TableHeaderCell className="px-2">Sujet</TableHeaderCell>
                  <TableHeaderCell>Catégorie</TableHeaderCell>
                  <TableHeaderCell>Créée le</TableHeaderCell>
                  <TableHeaderCell>Dernier échange</TableHeaderCell>
                  <TableHeaderCell>État</TableHeaderCell>
                  <TableHeaderCell>Actions</TableHeaderCell>
                </TableRow>
              </TableHead>
              <TableBody className="max-sm:flex max-sm:flex-col max-sm:gap-2">
                {items.map((ticket) => (
                  <TicketTableRow key={ticket.id} ticket={ticket} unread={unreadOf(ticket)} />
                ))}
              </TableBody>
            </Table>
          </div>
        )}
      </TabPanel>
    </Tabs>
  );
}
