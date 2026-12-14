'use client';

import { Badge, EntityCell, Icon, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { CheckCircle2, Eye, House, Wrench } from 'lucide-react';
import { ActionMenu, useGestionNavigation } from '../../../locataires/kit';
import type { ActionItem } from '../../../locataires/kit';
import { formatDateFr } from '../../../locataires/kit/dates';
import { maintenancePaths } from '../../../maintenance/paths';
import { useRubricLabels } from '../parts/choices';
import { moneyText, settlementLabel } from '../labels';
import { chargesPaths } from '../paths';
import { canApprove } from '../permissions';
import { useChargesPermissions } from '../hooks';
import type { ExpenseFilterState, ExpenseSort } from './expenseFilters';
import type { ExpenseOverviewRow } from './schemas';
import { expenseKey, expenseStateBadge, placeDetail, placeName, recoverableText, supplierName } from './expenseView';

const LINK = 'font-medium text-action-on-subtle underline-offset-2 hover:underline';

export function ExpensesTable({ rows, filters, columns, selection, onSort }: {
  rows: readonly ExpenseOverviewRow[];
  filters: ExpenseFilterState;
  columns: readonly string[];
  selection: Selection;
  onSort: (sort: ExpenseSort, direction: 'asc' | 'desc') => void;
}) {
  const shown = (column: string) => columns.includes(column);
  const sortOf = (sort: ExpenseSort) => (filters.sort === sort ? filters.direction : null);
  const toggle = (sort: ExpenseSort) => () => {
    const initial = sort === 'supplier' ? 'asc' : 'desc';
    onSort(sort, filters.sort !== sort ? initial : filters.direction === 'asc' ? 'desc' : 'asc');
  };
  const rubrics = useRubricLabels();

  return (
    <Table density="list" aria-label="Dépenses" scrollLabel="Dépenses, défilement horizontal">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          {shown('date') ? <SortHeaderCell sort={sortOf('date')} onSort={toggle('date')}>Date</SortHeaderCell> : null}
          <SortHeaderCell sort={sortOf('supplier')} onSort={toggle('supplier')}>Fournisseur</SortHeaderCell>
          {shown('property') ? <TableHeaderCell>Bien et mandant</TableHeaderCell> : null}
          {shown('category') ? <TableHeaderCell>Catégorie</TableHeaderCell> : null}
          {shown('amount') ? <SortHeaderCell numeric sort={sortOf('amount')} onSort={toggle('amount')}>Montant TTC</SortHeaderCell> : null}
          {shown('recoverable') ? <TableHeaderCell>Refacturable</TableHeaderCell> : null}
          {shown('settlement') ? <TableHeaderCell>Règlement</TableHeaderCell> : null}
          {shown('state') ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell>Actions</TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => <Row key={expenseKey(row)} row={row} shown={shown} selection={selection} rubricOf={rubrics.labelOf} />)}
      </TableBody>
    </Table>
  );
}

function Row({ row, shown, selection, rubricOf }: {
  row: ExpenseOverviewRow;
  shown: (column: string) => boolean;
  selection: Selection;
  rubricOf: (key: string) => string;
}) {
  const { Link, push } = useGestionNavigation();
  const permissions = useChargesPermissions();
  const key = expenseKey(row);
  const supplier = supplierName(row);
  const href = row.intervention ? maintenancePaths.intervention(row.intervention.id) : chargesPaths.expense(row.id);
  const badge = expenseStateBadge[row.state];
  const actions: ActionItem[] = row.source === 'supplier_invoice'
    ? [{ id: 'intervention', label: 'Voir l’intervention', icon: Wrench, onSelect: () => { push(href); } }]
    : [
      { id: 'view', label: 'Voir la dépense', icon: Eye, onSelect: () => { push(href); } },
      ...(row.state === 'to_approve' && canApprove(permissions) ? [{ id: 'approve', label: 'Ouvrir pour valider', icon: CheckCircle2, onSelect: () => { push(href); } }] : []),
    ];

  return (
    <TableRow selected={selection.isSelected(key)}>
      <SelectCell checked={selection.isSelected(key)} onToggle={() => { selection.toggle(key); }} label={`Sélectionner ${supplier}, ${formatDateFr(row.date)}`} />
      {shown('date') ? <TableCell><Link href={href} className={LINK}>{formatDateFr(row.date)}</Link></TableCell> : null}
      <TableCell strong>
        {shown('date') ? supplier : <Link href={href} className={LINK}>{supplier}</Link>}
      </TableCell>
      {shown('property') ? (
        <TableCell>
          <EntityCell
            media={<span aria-hidden="true" className="inline-flex size-8 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle"><Icon icon={House} /></span>}
            title={placeName(row)}
            subtitle={placeDetail(row)}
          />
        </TableCell>
      ) : null}
      {shown('category') ? <TableCell>{row.category.label}</TableCell> : null}
      {shown('amount') ? <TableCell numeric>{moneyText(row.amount)}</TableCell> : null}
      {shown('recoverable') ? (
        <TableCell>
          {row.recoverable ? (
            <span className="flex flex-col">
              <span title={moneyText(row.recoverable.amount)}>{recoverableText[row.recoverable.state]}</span>
              {row.recoverable.state === 'partial' && row.recoverable.rubric ? <span className="text-caption text-fg-subtle">{rubricOf(row.recoverable.rubric)}</span> : null}
            </span>
          ) : '—'}
        </TableCell>
      ) : null}
      {shown('settlement') ? <TableCell>{row.settlement ? settlementLabel[row.settlement] : '—'}</TableCell> : null}
      {shown('state') ? <TableCell><Badge tone={badge.tone}>{badge.label}</Badge></TableCell> : null}
      <TableCell>
        <ActionMenu label={`Plus d’actions sur ${supplier}, ${formatDateFr(row.date)}`} items={actions} />
      </TableCell>
    </TableRow>
  );
}
