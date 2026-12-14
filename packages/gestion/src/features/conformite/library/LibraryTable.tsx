'use client';

import { Badge, EntityCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { ReactNode } from 'react';
import { ActionMenu } from '../../locataires/kit/ActionMenu';
import type { ActionItem } from '../../locataires/kit/ActionMenu';
import { formatDateFr } from '../../locataires/kit/dates';
import { formatSize, isReadable, libraryKindLabel, librarySubjectLabel, scanBadge } from './labels';
import type { LibraryCriteria, LibraryRegisterRow, LibrarySort } from './register';

export const LIBRARY_COLUMNS: readonly { value: string; label: string; sort?: LibrarySort; numeric?: boolean; locked?: boolean; sharingOnly?: boolean }[] = [
  { value: 'file', label: 'Fichier', sort: 'name', locked: true },
  { value: 'subject', label: 'Rattaché à' },
  { value: 'kind', label: 'Catégorie' },
  { value: 'sharing', label: 'Partage', sharingOnly: true },
  { value: 'size', label: 'Taille', sort: 'size', numeric: true },
  { value: 'filed_on', label: 'Date', sort: 'filed_on' },
];

export const subjectText = (row: Pick<LibraryRegisterRow, 'subject'>): string =>
  row.subject === null ? 'Aucun objet' : (row.subject.label ?? librarySubjectLabel[row.subject.type]);

function fileCell(row: LibraryRegisterRow): ReactNode {
  const scan = isReadable(row.file.scan_status) ? null : scanBadge[row.file.scan_status];
  return (
    <span className="flex min-w-0 flex-col items-start gap-1">
      <EntityCell title={row.file.name} subtitle={row.description ?? undefined} />
      {scan ? <Badge tone={scan.tone}>{scan.label}</Badge> : null}
      {scan?.hint ? <span className="max-w-[280px] text-caption whitespace-normal text-fg-subtle">{scan.hint}</span> : null}
    </span>
  );
}

function sharingCell(sharing: LibraryRegisterRow['sharing']): ReactNode {
  if (sharing === null) return '—';
  if (!sharing.mandant && !sharing.tenant) return <Badge tone="neutral">Interne</Badge>;
  return (
    <span className="flex gap-1">
      {sharing.mandant ? <Badge tone="info">Mandant</Badge> : null}
      {sharing.tenant ? <Badge tone="info">Locataire</Badge> : null}
    </span>
  );
}

function cell(row: LibraryRegisterRow, column: string): ReactNode {
  if (column === 'file') return fileCell(row);
  if (column === 'subject') return subjectText(row);
  if (column === 'kind') return libraryKindLabel[row.kind];
  if (column === 'sharing') return sharingCell(row.sharing);
  if (column === 'size') return formatSize(row.file.size_bytes);
  return formatDateFr(row.created_at.slice(0, 10));
}

export interface LibraryTableProps {
  rows: readonly LibraryRegisterRow[];
  visible: readonly string[];
  canReadSharing: boolean;
  criteria: LibraryCriteria;
  onSort: (sort: LibrarySort) => void;
  actionsFor: (row: LibraryRegisterRow) => ActionItem[];
}

export function LibraryTable({ rows, visible, canReadSharing, criteria, onSort, actionsFor }: LibraryTableProps) {
  const columns = LIBRARY_COLUMNS.filter((column) => (column.locked === true || visible.includes(column.value)) && (canReadSharing || column.sharingOnly !== true));
  return (
    <Table density="list" scrollLabel="Documents" aria-label="Documents de la bibliothèque">
      <TableHead>
        <TableRow>
          {columns.map((column) => {
            const { sort } = column;
            return sort ? (
              <SortHeaderCell key={column.value} numeric={column.numeric ?? false} sort={criteria.sort === sort ? criteria.direction : null} onSort={() => { onSort(sort); }}>
                {column.label}
              </SortHeaderCell>
            ) : (
              <TableHeaderCell key={column.value}>{column.label}</TableHeaderCell>
            );
          })}
          <TableHeaderCell numeric><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const actions = actionsFor(row);
          return (
            <TableRow key={row.id}>
              {columns.map((column) => <TableCell key={column.value} numeric={column.numeric ?? false}>{cell(row, column.value)}</TableCell>)}
              <TableCell numeric>{actions.length > 0 ? <ActionMenu label={`Plus d’actions, ${row.file.name}`} items={actions} /> : null}</TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
