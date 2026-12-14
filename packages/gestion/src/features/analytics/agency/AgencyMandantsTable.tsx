'use client';

import { Avatar, EmptyState, EntityCell, ListCard, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableRow } from '@eguardimmo/ui';
import { UsersRound } from 'lucide-react';
import { useState } from 'react';
import { formatMoney } from '../../../format/money';
import { initialsOf, plural } from '../../biens/lib/text';
import { useGestionNavigation } from '../../locataires/kit';
import { sortRows } from './model';
import type { Sort, SortKey } from './model';
import type { AgencyMandantRow } from './schemas';

const COLUMNS: readonly { key: SortKey; label: string; numeric: boolean }[] = [
  { key: 'name', label: 'Mandant', numeric: false },
  { key: 'revenue', label: 'Revenus', numeric: true },
  { key: 'expenses', label: 'Dépenses', numeric: true },
  { key: 'net', label: 'Net', numeric: true },
];

const money = (value: AgencyMandantRow['net']): string => formatMoney(value.amount, value.currency);

export function AgencyMandantsTable({ rows }: { rows: readonly AgencyMandantRow[] }) {
  const { Link } = useGestionNavigation();
  const [sort, setSort] = useState<Sort>({ key: 'revenue', direction: 'desc' });
  const sortBy = (key: SortKey) => {
    setSort((current) => (current.key === key ? { key, direction: current.direction === 'asc' ? 'desc' : 'asc' } : { key, direction: key === 'name' ? 'asc' : 'desc' }));
  };

  return (
    <ListCard aria-label="Résultats par mandant">
      {rows.length === 0 ? (
        <EmptyState icon={UsersRound} title="Aucun mandant sur la période" description="Aucun lot sous mandat ne correspond à la période et aux filtres choisis." />
      ) : (
        <Table density="list" scrollLabel="Tableau des résultats par mandant">
          <TableHead>
            <TableRow>
              {COLUMNS.map((column) => (
                <SortHeaderCell key={column.key} numeric={column.numeric} sort={sort.key === column.key ? sort.direction : null} onSort={() => { sortBy(column.key); }}>
                  {column.label}
                </SortHeaderCell>
              ))}
            </TableRow>
          </TableHead>
          <TableBody>
            {sortRows(rows, sort).map((row) => (
              <TableRow key={row.mandant_id}>
                <TableCell>
                  <EntityCell
                    media={<Avatar initials={initialsOf(row.name ?? '?')} size="md" />}
                    title={
                      <Link href={`/mandants/${row.mandant_id}`} className="underline-offset-2 hover:underline">
                        {row.name ?? 'Mandant sans nom'}
                      </Link>
                    }
                    subtitle={plural(row.unit_count, 'lot')}
                  />
                </TableCell>
                <TableCell numeric strong>{money(row.revenue)}</TableCell>
                <TableCell numeric>{money(row.expenses)}</TableCell>
                <TableCell numeric strong>{money(row.net)}</TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      )}
    </ListCard>
  );
}
