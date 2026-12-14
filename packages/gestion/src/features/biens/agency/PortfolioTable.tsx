'use client';

import { Badge, EntityCell, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import type { ReactNode } from 'react';
import { RowActions } from '../components/RowActions';
import { useBiensEnvironment } from '../environment';
import { biensPaths } from '../paths';
import type { PortfolioRow } from './api/schemas';
import type { Criteria, PortfolioSort } from './criteria';
import { cityLine, exactMoney, lettingLabel, statePill, tenantNames, unitSummary } from './format';
import { rowMenu } from './rowMenu';
import { Thumb } from './Thumb';
import { usePortfolioSource } from './source';

export interface ColumnDefinition {
  value: string;
  label: string;
  sort: PortfolioSort;
  numeric?: boolean;
  locked?: boolean;
}

export const COLUMNS: readonly ColumnDefinition[] = [
  { value: 'unit', label: 'Bien', sort: 'reference', locked: true },
  { value: 'address', label: 'Adresse', sort: 'address' },
  { value: 'letting', label: 'Location', sort: 'letting' },
  { value: 'mandant', label: 'Mandant', sort: 'mandant' },
  { value: 'tenant', label: 'Locataire', sort: 'tenant' },
  { value: 'rent', label: 'Loyer CC', sort: 'rent', numeric: true },
  { value: 'debt', label: 'Dette', sort: 'debt', numeric: true },
  { value: 'state', label: 'État', sort: 'state' },
];

const absent = <span className="text-fg-subtle">—</span>;

export interface PortfolioTableProps {
  rows: readonly PortfolioRow[];
  visible: readonly string[];
  criteria: Criteria;
  onSort: (sort: PortfolioSort) => void;
  selection: Selection;
  onArchive: (row: PortfolioRow) => void;
}

export function PortfolioTable({ rows, visible, criteria, onSort, selection, onArchive }: PortfolioTableProps) {
  const { Link } = useBiensEnvironment();
  const source = usePortfolioSource();
  const columns = COLUMNS.filter((column) => column.locked === true || visible.includes(column.value));

  const cell = (row: PortfolioRow, column: string): ReactNode => {
    if (column === 'address') {
      return (
        <span className="flex max-w-[190px] flex-col leading-[18px]">
          <span className="truncate">{row.unit.address.line1}</span>
          <span className="truncate text-caption font-normal text-fg-subtle">{cityLine(row)}</span>
        </span>
      );
    }
    if (column === 'letting') return lettingLabel(row);
    if (column === 'mandant') return row.mandate?.mandant.display_name ?? absent;
    if (column === 'tenant') return tenantNames(row) || absent;
    if (column === 'rent') return row.rent ? exactMoney(row.rent.total) : absent;
    if (column === 'debt') return row.debt ? <span className="font-semibold text-fg-danger">{exactMoney(row.debt.amount)}</span> : absent;
    const pill = statePill(row);
    return <Badge tone={pill.tone}>{pill.label}</Badge>;
  };

  return (
    <Table density="list" scrollLabel="Biens sous mandat">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          {columns.map((column) => (
            <SortHeaderCell
              key={column.value}
              numeric={column.numeric ?? false}
              sort={criteria.sort === column.sort ? criteria.direction : null}
              onSort={() => { onSort(column.sort); }}
            >
              {column.label}
            </SortHeaderCell>
          ))}
          <TableHeaderCell numeric>
            <span className="sr-only">Actions</span>
          </TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const { id, reference, cover_photo_id: cover } = row.unit;
          return (
            <TableRow key={id} selected={selection.isSelected(id)}>
              <SelectCell checked={selection.isSelected(id)} onToggle={() => { selection.toggle(id); }} label={`Sélectionner ${reference}`} />
              {columns.map((column) =>
                column.value === 'unit' ? (
                  <TableCell key={column.value}>
                    <EntityCell
                      media={
                        <Link href={biensPaths.lot(id)} aria-label={`Ouvrir la fiche de ${reference}`} className="shrink-0 overflow-hidden rounded-md py-0!">
                          <Thumb url={cover ? source.photoUrl(id, cover) : null} className="h-12 w-16" />
                        </Link>
                      }
                      title={
                        <Link href={biensPaths.lot(id)} className="hover:underline">
                          {reference}
                        </Link>
                      }
                      subtitle={unitSummary(row)}
                    />
                  </TableCell>
                ) : (
                  <TableCell key={column.value} numeric={column.numeric ?? false}>
                    {cell(row, column.value)}
                  </TableCell>
                ),
              )}
              <TableCell numeric>
                <RowActions name={reference} items={rowMenu(row, () => { onArchive(row); })} />
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
