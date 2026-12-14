'use client';

import { Avatar, EntityCell, Icon, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { House } from 'lucide-react';
import { defaultDirection } from './debtFilters';
import type { DebtFilterState } from './debtFilters';
import { debtTitle, nextStepLabel, tenantLabel } from './debtLabels';
import type { DebtPage, DebtRow, DebtSort } from './debtModel';
import { recoveryPaths } from './paths';
import { rentPaths } from '../rent/paths';
import { moneyText } from '../rent/labels';
import { ActionMenu, useGestionNavigation } from '../../locataires/kit';
import type { ActionItem } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { locatairesPaths } from '../../locataires/paths';
import { links } from '../../locataires/kit/links';
import { percent } from '../../../format/money';

export const debtKey = (row: DebtRow): string => `${row.leaseId}|${row.partyId}|${row.case?.id ?? ''}`;

export const initialsOf = (name: string): string =>
  name.split(/\s+/).filter(Boolean).map((part) => part.charAt(0)).join('').slice(0, 2);

const FOCUS = 'hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus';

export function DebtsTable({
  page,
  filters,
  columns,
  selection,
  writable,
  onSort,
  onRemind,
}: {
  page: DebtPage;
  filters: DebtFilterState;
  columns: readonly string[];
  selection: Selection;
  writable: boolean;
  onSort: (sort: DebtSort, direction: 'asc' | 'desc') => void;
  onRemind: (row: DebtRow) => void;
}) {
  const shown = (column: string) => columns.includes(column);
  const sortOf = (sort: DebtSort) => (filters.sort === sort ? filters.direction : null);
  const toggle = (sort: DebtSort) => () => {
    const next = filters.sort === sort ? (filters.direction === 'asc' ? 'desc' : 'asc') : defaultDirection(sort);
    onSort(sort, next);
  };

  return (
    <Table density="list" aria-label="Dettes des locataires" scrollLabel="Dettes, défilement horizontal">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell sort={sortOf('tenant')} onSort={toggle('tenant')}>Locataire</SortHeaderCell>
          {shown('unit') ? <TableHeaderCell>Logement</TableHeaderCell> : null}
          {shown('mandant') ? <TableHeaderCell>Mandant</TableHeaderCell> : null}
          {shown('due') ? <SortHeaderCell sort={sortOf('due_date')} onSort={toggle('due_date')}>Échéance</SortHeaderCell> : null}
          {shown('outstanding') ? <SortHeaderCell numeric sort={sortOf('outstanding')} onSort={toggle('outstanding')}>Reste dû</SortHeaderCell> : null}
          {shown('late') ? <SortHeaderCell sort={sortOf('days_overdue')} onSort={toggle('days_overdue')}>Retard</SortHeaderCell> : null}
          {shown('reminder') ? <TableHeaderCell>Dernière relance</TableHeaderCell> : null}
          {shown('next') ? <TableHeaderCell>Prochaine étape</TableHeaderCell> : null}
          <TableHeaderCell>Actions</TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {page.rows.map((row) => (
          <Row key={debtKey(row)} row={row} total={page.summary.total.amount} shown={shown} selection={selection} writable={writable} onRemind={onRemind} />
        ))}
        <TableRow total>
          <TableCell />
          <TableCell>Total</TableCell>
          {shown('unit') ? <TableCell /> : null}
          {shown('mandant') ? <TableCell /> : null}
          {shown('due') ? <TableCell /> : null}
          {shown('outstanding') ? <TableCell numeric className="text-fg-danger">{moneyText(page.totalOutstanding)}</TableCell> : null}
          {shown('late') ? <TableCell /> : null}
          {shown('reminder') ? <TableCell /> : null}
          {shown('next') ? <TableCell /> : null}
          <TableCell />
        </TableRow>
      </TableBody>
    </Table>
  );
}

function Row({
  row,
  total,
  shown,
  selection,
  writable,
  onRemind,
}: {
  row: DebtRow;
  total: number;
  shown: (column: string) => boolean;
  selection: Selection;
  writable: boolean;
  onRemind: (row: DebtRow) => void;
}) {
  const { Link, push } = useGestionNavigation();
  const key = debtKey(row);
  const name = tenantLabel(row.partyName);
  const owed = row.outstanding.amount > 0;
  const actions: ActionItem[] = [
    { id: 'sheet', label: 'Voir la fiche impayé', onSelect: () => { push(recoveryPaths.debt(row.partyId, row.leaseId)); } },
    { id: 'account', label: 'Voir le compte du locataire', onSelect: () => { push(locatairesPaths.account(row.partyId)); } },
    ...(writable && owed && row.nextStep !== null ? [{ id: 'remind', label: 'Envoyer une relance', onSelect: () => { onRemind(row); } }] : []),
    ...(writable && owed ? [{ id: 'pay', label: 'Saisir un paiement', onSelect: () => { push(rentPaths.newPayment(row.leaseId)); } }] : []),
    ...(row.case ? [{ id: 'case', label: `Voir le dossier ${row.case.number}`, onSelect: () => { push(recoveryPaths.case(row.case?.id ?? '')); } }] : []),
    ...(row.unit ? [{ id: 'unit', label: 'Voir le lot', onSelect: () => { push(links.unit(row.unit?.id ?? '')); } }] : []),
  ];

  return (
    <TableRow selected={selection.isSelected(key)}>
      <SelectCell checked={selection.isSelected(key)} onToggle={() => { selection.toggle(key); }} label={`Sélectionner ${name}, ${debtTitle(row)}`} />
      <TableCell>
        <EntityCell
          media={<Avatar initials={initialsOf(name)} size="md" />}
          title={<Link href={recoveryPaths.debt(row.partyId, row.leaseId)} className={FOCUS}>{name}</Link>}
          subtitle={`Bail ${row.leaseReference}`}
        />
      </TableCell>
      {shown('unit') ? (
        <TableCell>
          {row.unit ? (
            <span className="inline-flex items-center gap-2">
              <span aria-hidden="true" className="inline-flex size-7 items-center justify-center rounded-md bg-muted text-fg-subtle"><Icon icon={House} /></span>
              {row.unit.reference}
            </span>
          ) : '—'}
        </TableCell>
      ) : null}
      {shown('mandant') ? <TableCell>{row.mandant?.name ?? '—'}</TableCell> : null}
      {shown('due') ? <TableCell>{formatDateFr(row.oldestDueDate)}</TableCell> : null}
      {shown('outstanding') ? (
        <TableCell numeric className={owed ? 'text-fg-danger' : undefined}>
          {moneyText(row.outstanding)}
          {owed && total > 0 ? (
            <span aria-hidden="true" className="ml-2 inline-flex h-1.5 w-7 overflow-hidden rounded-full bg-muted align-middle sm:w-10">
              <span className="block h-full bg-danger-solid" style={{ width: `${String(Math.min(100, percent(row.outstanding.amount, total)))}%` }} />
            </span>
          ) : null}
        </TableCell>
      ) : null}
      {shown('late') ? <TableCell>{row.daysOverdue === null ? '—' : `${String(row.daysOverdue)} ${row.daysOverdue > 1 ? 'jours' : 'jour'}`}</TableCell> : null}
      {shown('reminder') ? <TableCell>{formatDateFr(row.reminders.lastOn)}</TableCell> : null}
      {shown('next') ? <TableCell>{row.nextStep === null ? (row.case?.closedOn ? `Soldée le ${formatDateFr(row.case.closedOn)}` : '—') : nextStepLabel[row.nextStep]}</TableCell> : null}
      <TableCell>
        <ActionMenu label={`Plus d’actions sur ${name}, ${debtTitle(row)}`} items={actions} />
      </TableCell>
    </TableRow>
  );
}
