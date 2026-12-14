'use client';

import { Badge, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, cx } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { FileText, FolderOpen } from 'lucide-react';
import { ActionMenu, useGestionNavigation } from '../../../locataires/kit';
import { moneyText } from '../labels';
import { chargesPaths } from '../paths';
import { balanceText, statementBadge, tenantName, unitName } from './statementView';
import type { StatementFilterState, StatementSort } from './statementView';
import type { StatementOverviewRow } from './schemas';

export function StatementsTable({ rows, filters, columns, selection, onSort }: {
  rows: readonly StatementOverviewRow[];
  filters: StatementFilterState;
  columns: readonly string[];
  selection: Selection;
  onSort: (sort: StatementSort, direction: 'asc' | 'desc') => void;
}) {
  const { Link, push } = useGestionNavigation();
  const shown = (column: string) => columns.includes(column);
  const sortOf = (sort: StatementSort) => (filters.sort === sort ? filters.direction : null);
  const toggle = (sort: StatementSort) => () => {
    const initial = sort === 'unit' || sort === 'tenant' ? 'asc' : 'desc';
    onSort(sort, filters.sort !== sort ? initial : filters.direction === 'asc' ? 'desc' : 'asc');
  };

  return (
    <Table density="list" aria-label="Régularisations de charges" scrollLabel="Régularisations de charges, défilement horizontal">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell sort={sortOf('unit')} onSort={toggle('unit')}>Bien et locataire</SortHeaderCell>
          {shown('year') ? <TableHeaderCell>Exercice</TableHeaderCell> : null}
          {shown('provisions') ? <SortHeaderCell numeric sort={sortOf('provisions')} onSort={toggle('provisions')}>Provisions versées</SortHeaderCell> : null}
          {shown('actual') ? <SortHeaderCell numeric sort={sortOf('actual')} onSort={toggle('actual')}>Charges réelles</SortHeaderCell> : null}
          {shown('balance') ? <SortHeaderCell numeric sort={sortOf('balance')} onSort={toggle('balance')}>Solde</SortHeaderCell> : null}
          {shown('state') ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell>Actions</TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const badge = statementBadge(row);
          const name = `${unitName(row)}, ${tenantName(row)}`;
          const href = chargesPaths.statement(row.id);
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} label={`Sélectionner ${name}`} />
              <TableCell>
                <span className="flex flex-col">
                  <Link href={href} className="font-semibold text-action-on-subtle underline-offset-2 hover:underline">{unitName(row)}</Link>
                  <span className="text-caption text-fg-subtle">{[tenantName(row), row.property.name].filter(Boolean).join(' · ')}</span>
                </span>
              </TableCell>
              {shown('year') ? <TableCell>{row.period.start.slice(0, 4)}</TableCell> : null}
              {shown('provisions') ? <TableCell numeric>{moneyText(row.provisions)}</TableCell> : null}
              {shown('actual') ? <TableCell numeric>{moneyText(row.actual)}</TableCell> : null}
              {shown('balance') ? (
                <TableCell numeric>
                  <span className={cx('font-semibold', row.balance.amount > 0 && 'text-fg-danger', row.balance.amount < 0 && 'text-success-fg')}>{balanceText(row.balance)}</span>
                </TableCell>
              ) : null}
              {shown('state') ? <TableCell><Badge tone={badge.tone}>{badge.label}</Badge></TableCell> : null}
              <TableCell>
                <ActionMenu
                  label={`Plus d’actions sur ${name}`}
                  items={[
                    { id: 'statement', label: 'Voir le décompte', icon: FileText, onSelect: () => { push(href); } },
                    { id: 'exercise', label: 'Voir l’exercice', icon: FolderOpen, onSelect: () => { push(chargesPaths.exercise(row.exercise_id)); } },
                  ]}
                />
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
