'use client';

import { Avatar, Badge, EntityCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { Eye, Pencil } from 'lucide-react';
import type { ReactNode } from 'react';
import { initialsFrom } from '../../locataires/agency/format';
import { useGestionNavigation } from '../../locataires/kit';
import { ActionMenu } from '../../locataires/kit/ActionMenu';
import type { ActionItem } from '../../locataires/kit/ActionMenu';
import { directoryPaths } from '../paths';
import { categoryText, propertiesText } from './register';
import type { ContactCriteria, ContactRow, ContactSort } from './register';

export const CONTACT_COLUMNS = [
  { value: 'contact', label: 'Contact', locked: true },
  { value: 'category', label: 'Catégorie', locked: false },
  { value: 'phone', label: 'Téléphone', locked: false },
  { value: 'email', label: 'E-mail', locked: false },
  { value: 'properties', label: 'Biens suivis', locked: false },
];

export function ContactsTable({ rows, visible, criteria, canWrite, onSort }: { rows: readonly ContactRow[]; visible: readonly string[]; criteria: ContactCriteria; canWrite: boolean; onSort: (sort: ContactSort) => void }) {
  const { Link, push } = useGestionNavigation();
  const columns = CONTACT_COLUMNS.filter((column) => column.locked || visible.includes(column.value));
  const cell = (row: ContactRow, column: string): ReactNode => {
    if (column === 'category') return categoryText(row);
    if (column === 'phone') return row.phone ?? '—';
    if (column === 'email') return row.email ?? '—';
    if (column === 'properties') return propertiesText(row);
    const subtitle = row.profession ?? categoryText(row);
    return (
      <span className="flex min-w-0 items-center gap-2">
        <EntityCell
          media={<Avatar size="md" initials={initialsFrom(row.display_name)} />}
          title={<Link href={directoryPaths.contact(row.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{row.display_name}</Link>}
          subtitle={subtitle === '—' ? undefined : subtitle}
        />
        {row.is_archived ? <Badge tone="neutral">Archivé</Badge> : null}
      </span>
    );
  };
  const actions = (row: ContactRow): ActionItem[] => [
    { id: 'view', label: 'Ouvrir la fiche', icon: Eye, onSelect: () => { push(directoryPaths.contact(row.id)); } },
    ...(canWrite && !row.is_archived ? [{ id: 'edit', label: 'Modifier', icon: Pencil, onSelect: () => { push(directoryPaths.contactEdit(row.id)); } }] : []),
  ];
  return (
    <Table density="list" scrollLabel="Contacts" aria-label="Contacts">
      <TableHead>
        <TableRow>
          {columns.map((column) =>
            column.value === 'contact' ? (
              <SortHeaderCell key={column.value} sort={criteria.sort === 'name' ? criteria.direction : null} onSort={() => { onSort('name'); }}>{column.label}</SortHeaderCell>
            ) : (
              <TableHeaderCell key={column.value}>{column.label}</TableHeaderCell>
            ),
          )}
          <TableHeaderCell numeric><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => (
          <TableRow key={row.id}>
            {columns.map((column) => <TableCell key={column.value}>{cell(row, column.value)}</TableCell>)}
            <TableCell numeric><ActionMenu label={`Plus d’actions, ${row.display_name}`} items={actions(row)} /></TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
