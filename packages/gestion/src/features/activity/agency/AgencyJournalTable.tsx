'use client';

import { Avatar, IconButton, Menu, MenuContent, MenuItem, MenuTrigger, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, Tooltip } from '@eguardimmo/ui';
import { Ellipsis, ExternalLink, FileSearch } from 'lucide-react';
import { initialsOf } from '../../biens/lib/text';
import { useGestionNavigation } from '../../locataires/kit';
import { formatDateTimeFr } from '../../orgapi/zone';
import { actorText, subjectHref } from '../labels';
import type { ActivityEntry } from '../model';
import { objectText, summaryText } from './format';

export interface AgencyJournalTableProps {
  entries: readonly ActivityEntry[];
  timezone: string;
  visible: readonly string[];
  oldestFirst: boolean;
  onSortByDate: () => void;
  onOpen: (id: string) => void;
}

function RowMenu({ entry, when, onOpen }: { entry: ActivityEntry; when: string; onOpen: (id: string) => void }) {
  const { push } = useGestionNavigation();
  const href = entry.subject === null ? null : subjectHref(entry.subject);
  return (
    <Menu>
      <Tooltip content="Plus d’actions">
        <MenuTrigger asChild>
          <IconButton label={`Plus d’actions, ${entry.label} du ${when}`} icon={Ellipsis} aria-haspopup="menu" />
        </MenuTrigger>
      </Tooltip>
      <MenuContent width="md">
        <MenuItem icon={FileSearch} onSelect={() => { onOpen(entry.id); }}>Détail de l’entrée</MenuItem>
        {href === null ? null : <MenuItem icon={ExternalLink} onSelect={() => { push(href); }}>Ouvrir la fiche</MenuItem>}
      </MenuContent>
    </Menu>
  );
}

export function AgencyJournalTable({ entries, timezone, visible, oldestFirst, onSortByDate, onOpen }: AgencyJournalTableProps) {
  const { Link } = useGestionNavigation();
  const shows = (column: string) => visible.includes(column);

  return (
    <Table density="list" scrollLabel="Tableau des entrées du journal">
      <TableHead>
        <TableRow>
          <SortHeaderCell sort={oldestFirst ? 'asc' : 'desc'} onSort={onSortByDate}>Date</SortHeaderCell>
          {shows('actor') ? <TableHeaderCell>Par</TableHeaderCell> : null}
          <TableHeaderCell>Action</TableHeaderCell>
          {shows('object') ? <TableHeaderCell>Objet</TableHeaderCell> : null}
          {shows('detail') ? <TableHeaderCell>Détail</TableHeaderCell> : null}
          <TableHeaderCell>Actions</TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {entries.map((entry) => {
          const when = formatDateTimeFr(entry.occurredAt, timezone);
          const actor = actorText(entry.actor);
          const href = entry.subject === null ? null : subjectHref(entry.subject);
          return (
            <TableRow key={entry.id}>
              <TableCell className="whitespace-nowrap">{when}</TableCell>
              {shows('actor') ? (
                <TableCell>
                  <span className="flex items-center gap-2">
                    <Avatar initials={initialsOf(actor)} size="sm" />
                    {actor}
                  </span>
                </TableCell>
              ) : null}
              <TableCell strong>{entry.label}</TableCell>
              {shows('object') ? (
                <TableCell>
                  {entry.subject === null ? '—' : href === null ? objectText(entry.subject) : <Link href={href} className="text-action-on-subtle underline-offset-2 hover:underline">{objectText(entry.subject)}</Link>}
                </TableCell>
              ) : null}
              {shows('detail') ? <TableCell>{summaryText(entry.summary) ?? '—'}</TableCell> : null}
              <TableCell>
                <RowMenu entry={entry} when={when} onOpen={onOpen} />
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
