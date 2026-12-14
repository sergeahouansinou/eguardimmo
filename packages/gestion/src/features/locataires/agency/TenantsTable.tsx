'use client';

import {
  Avatar,
  Badge,
  EntityCell,
  Icon,
  ProgressBar,
  SelectAllCell,
  SelectCell,
  SortHeaderCell,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeaderCell,
  TableRow,
} from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { House } from 'lucide-react';
import type { ReactNode } from 'react';
import { ActionMenu } from '../kit/ActionMenu';
import type { ActionItem } from '../kit/ActionMenu';
import { formatDateFr } from '../kit/dates';
import { useGestionNavigation } from '../kit/navigation';
import { locatairesPaths } from '../paths';
import type { TenantRow } from './api/schemas';
import type { SortKey, TenantCriteria } from './criteria';
import { exactMoney, initialsFrom, sinceLabel, situationOf, tenantKind, unitAddress, unitTitle } from './format';

export interface TenantColumn {
  value: string;
  label: string;
  sort?: SortKey;
  numeric?: boolean;
  locked?: boolean;
  optional?: boolean;
}

export const TENANT_COLUMNS: readonly TenantColumn[] = [
  { value: 'tenant', label: 'Locataire', sort: 'name', locked: true },
  { value: 'unit', label: 'Logement', sort: 'unit' },
  { value: 'mandant', label: 'Mandant', sort: 'mandant' },
  { value: 'rent', label: 'Loyer CC', sort: 'rent', numeric: true },
  { value: 'debt', label: 'Dette', sort: 'debt', numeric: true },
  { value: 'paid_on', label: 'Payé le', sort: 'paid_on' },
  { value: 'situation', label: 'Situation' },
  { value: 'contact', label: 'Contact', optional: true },
  { value: 'kind', label: 'Type', optional: true },
];

export const DEFAULT_VISIBLE_COLUMNS = TENANT_COLUMNS.filter((column) => !column.optional).map((column) => column.value);

const absent = <span className="text-fg-subtle">—</span>;

export function DebtAmount({ row, largest }: { row: TenantRow; largest: number }) {
  if (!row.debt) return absent;
  const share = largest > 0 ? Math.round((row.debt.amount.amount * 100) / largest) : 0;
  return (
    <span className="inline-flex flex-col items-end gap-1">
      <span className="font-semibold text-fg-danger">{exactMoney(row.debt.amount)}</span>
      <ProgressBar value={share} label={`Dette de ${exactMoney(row.debt.amount)}`} className="w-16 [&>span]:bg-fg-danger" />
    </span>
  );
}

export interface TenantsTableProps {
  rows: readonly TenantRow[];
  visible: readonly string[];
  criteria: TenantCriteria;
  onSort: (key: SortKey) => void;
  selection: Selection;
  largestDebt: number;
  actionsFor: (row: TenantRow) => ActionItem[];
}

export function TenantsTable({ rows, visible, criteria, onSort, selection, largestDebt, actionsFor }: TenantsTableProps) {
  const { Link } = useGestionNavigation();
  const columns = TENANT_COLUMNS.filter((column) => column.locked === true || visible.includes(column.value));

  const cell = (row: TenantRow, column: string): ReactNode => {
    if (column === 'tenant') {
      return (
        <EntityCell
          media={<Avatar initials={initialsFrom(row.display_name)} size="md" />}
          title={
            <Link href={locatairesPaths.detail(row.id)} className="hover:underline">
              {row.display_name}
            </Link>
          }
          subtitle={sinceLabel(row.since)}
        />
      );
    }
    if (column === 'unit') {
      return row.unit ? (
        <EntityCell
          media={
            <span aria-hidden="true" className="inline-flex h-10 w-14 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle">
              <Icon icon={House} />
            </span>
          }
          title={unitTitle(row)}
          subtitle={unitAddress(row)}
        />
      ) : (
        absent
      );
    }
    if (column === 'mandant') return row.mandant?.display_name ?? absent;
    if (column === 'rent') return row.rent ? exactMoney(row.rent.total) : absent;
    if (column === 'debt') return <DebtAmount row={row} largest={largestDebt} />;
    if (column === 'paid_on') return row.last_payment ? formatDateFr(row.last_payment.received_on) : absent;
    if (column === 'contact') {
      return (
        <span className="flex max-w-[220px] flex-col leading-[18px]">
          <span className="truncate">{row.phone ?? '—'}</span>
          <span className="truncate text-caption font-normal text-fg-subtle">{row.email ?? '—'}</span>
        </span>
      );
    }
    if (column === 'kind') return tenantKind[row.kind];
    const pill = situationOf(row);
    return <Badge tone={pill.tone}>{pill.label}</Badge>;
  };

  return (
    <Table density="list" scrollLabel="Locataires">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          {columns.map((column) =>
            column.sort ? (
              <SortHeaderCell
                key={column.value}
                numeric={column.numeric ?? false}
                sort={criteria.sortKey === column.sort ? criteria.sortDirection : null}
                onSort={() => { if (column.sort) onSort(column.sort); }}
              >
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
          <TableRow key={row.id} selected={selection.isSelected(row.id)}>
            <SelectCell checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} label={`Sélectionner ${row.display_name}`} />
            {columns.map((column) => (
              <TableCell key={column.value} numeric={column.numeric ?? false}>
                {cell(row, column.value)}
              </TableCell>
            ))}
            <TableCell numeric>
              <ActionMenu label={`Plus d’actions, ${row.display_name}`} items={actionsFor(row)} />
            </TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
