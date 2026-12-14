'use client';

import { Avatar, Badge, EntityCell, Icon, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { House } from 'lucide-react';
import type { ReactNode } from 'react';
import { ActionMenu } from '../../locataires/kit/ActionMenu';
import type { ActionItem } from '../../locataires/kit/ActionMenu';
import { initialsFrom } from '../../locataires/agency/format';
import type { RegisterCriteria, RegisterRow, RegisterSort } from './register';
import { addressLine, endsOnText, registerBadge, tenantNames } from './registerView';

export const INSURANCE_COLUMNS: readonly { value: string; label: string; sort?: RegisterSort; locked?: boolean }[] = [
  { value: 'tenant', label: 'Locataire', sort: 'tenant', locked: true },
  { value: 'unit', label: 'Bien', sort: 'unit' },
  { value: 'insurer', label: 'Assureur' },
  { value: 'ends_on', label: 'Échéance', sort: 'ends_on' },
  { value: 'state', label: 'État' },
];

export interface InsuranceTableProps {
  rows: readonly RegisterRow[];
  visible: readonly string[];
  criteria: RegisterCriteria;
  onSort: (sort: RegisterSort) => void;
  selection: Selection;
  actionsFor: (row: RegisterRow) => ActionItem[];
}

function cell(row: RegisterRow, column: string): ReactNode {
  if (column === 'tenant') {
    const names = tenantNames(row);
    return <EntityCell media={<Avatar initials={initialsFrom(names)} size="md" />} title={names} subtitle={row.lease.reference} />;
  }
  if (column === 'unit') {
    return (
      <EntityCell
        media={<span aria-hidden="true" className="inline-flex h-10 w-14 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle"><Icon icon={House} /></span>}
        title={row.unit.reference}
        subtitle={addressLine(row)}
      />
    );
  }
  if (column === 'insurer') return row.insurer ?? '—';
  if (column === 'ends_on') return endsOnText(row);
  const badge = registerBadge(row);
  return (
    <span className="flex flex-col items-start gap-1">
      <Badge tone={badge.tone}>{badge.label}</Badge>
      {row.pending_submission_id === null ? null : <span className="text-caption text-fg-subtle">Attestation à examiner</span>}
    </span>
  );
}

export function InsuranceTable({ rows, visible, criteria, onSort, selection, actionsFor }: InsuranceTableProps) {
  const columns = INSURANCE_COLUMNS.filter((column) => column.locked === true || visible.includes(column.value));
  return (
    <Table density="list" scrollLabel="Assurances des locataires" aria-label="Assurances des locataires">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          {columns.map((column) => {
            const { sort } = column;
            return sort ? (
              <SortHeaderCell key={column.value} sort={criteria.sort === sort ? criteria.direction : null} onSort={() => { onSort(sort); }}>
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
        {rows.map((row) => (
          <TableRow key={row.lease.id} selected={selection.isSelected(row.lease.id)}>
            <SelectCell checked={selection.isSelected(row.lease.id)} onToggle={() => { selection.toggle(row.lease.id); }} label={`Sélectionner ${tenantNames(row)}`} />
            {columns.map((column) => <TableCell key={column.value}>{cell(row, column.value)}</TableCell>)}
            <TableCell numeric><ActionMenu label={`Plus d’actions, ${tenantNames(row)}`} items={actionsFor(row)} /></TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
