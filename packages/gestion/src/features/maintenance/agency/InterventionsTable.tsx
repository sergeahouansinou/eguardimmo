'use client';

import { Badge, EntityCell, Icon, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { BadgeTone } from '@eguardimmo/ui';
import { Eye, House } from 'lucide-react';
import type { ReactNode } from 'react';
import { ActionMenu } from '../../locataires/kit/ActionMenu';
import { formatDateFr } from '../../locataires/kit/dates';
import { useGestionNavigation } from '../../locataires/kit/navigation';
import { priorityBadge, statusBadge } from '../labels';
import type { Intervention, Priority } from '../model';
import { maintenancePaths } from '../paths';

export const INTERVENTION_COLUMNS = [
  { value: 'title', label: 'Sujet', locked: true },
  { value: 'property', label: 'Bien' },
  { value: 'supplier', label: 'Intervenant' },
  { value: 'due', label: 'Échéance' },
  { value: 'priority', label: 'Priorité' },
  { value: 'status', label: 'État' },
  { value: 'reference', label: 'Référence' },
];

export const DEFAULT_INTERVENTION_COLUMNS = INTERVENTION_COLUMNS.filter((column) => column.value !== 'reference').map((column) => column.value);

export const agencyPriorityTone: Record<Priority, BadgeTone> = { urgent: 'danger', normal: 'warning', low: 'info' };

export interface InterventionsTableProps {
  rows: readonly Intervention[];
  visible: readonly string[];
  sort: 'priority' | 'due';
  onSort: (sort: 'priority' | 'due') => void;
}

export function InterventionsTable({ rows, visible, sort, onSort }: InterventionsTableProps) {
  const { Link, push } = useGestionNavigation();
  const columns = INTERVENTION_COLUMNS.filter((column) => column.locked === true || visible.includes(column.value));

  const cell = (row: Intervention, column: string): ReactNode => {
    if (column === 'title') return <Link href={maintenancePaths.intervention(row.id)} className="font-semibold text-fg hover:underline [overflow-wrap:anywhere]">{row.title}</Link>;
    if (column === 'property') {
      const name = row.unit?.reference ?? row.property?.name;
      if (name === undefined) return '—';
      return (
        <EntityCell
          media={
            <span aria-hidden="true" className="inline-flex h-10 w-14 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle">
              <Icon icon={House} />
            </span>
          }
          title={name}
          subtitle={row.unit ? (row.mandant?.name ?? row.unit.propertyName) : 'Parties communes'}
        />
      );
    }
    if (column === 'supplier') return row.supplier?.name ?? '—';
    if (column === 'due') return <span className="whitespace-nowrap">{formatDateFr(row.dueOn)}</span>;
    if (column === 'priority') return <Badge tone={agencyPriorityTone[row.priority]}>{priorityBadge[row.priority].label}</Badge>;
    if (column === 'reference') return <span className="whitespace-nowrap">{row.reference}</span>;
    if (row.pendingQuote) return <Badge tone="warning">Devis à soumettre</Badge>;
    return <Badge tone={statusBadge[row.status].tone}>{statusBadge[row.status].label}</Badge>;
  };

  return (
    <Table density="list" aria-label="Interventions" scrollLabel="Interventions, défilement horizontal">
      <TableHead>
        <TableRow>
          {columns.map((column) =>
            column.value === 'due' ? (
              <SortHeaderCell key={column.value} sort={sort === 'due' ? 'asc' : null} onSort={() => { onSort(sort === 'due' ? 'priority' : 'due'); }}>
                {column.label}
              </SortHeaderCell>
            ) : (
              <TableHeaderCell key={column.value}>{column.label}</TableHeaderCell>
            ),
          )}
          <TableHeaderCell numeric>
            <span className="sr-only">Actions</span>
          </TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => (
          <TableRow key={row.id}>
            {columns.map((column) => (
              <TableCell key={column.value}>{cell(row, column.value)}</TableCell>
            ))}
            <TableCell numeric>
              <ActionMenu label={`Plus d’actions, ${row.title}`} items={[{ id: 'open', label: 'Ouvrir la fiche', icon: Eye, onSelect: () => { push(maintenancePaths.intervention(row.id)); } }]} />
            </TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
