'use client';

import { Avatar, Badge, EntityCell, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { Fragment } from 'react';
import { BUCKET_SHORT, followUpText, sumRows } from './agedBalanceView';
import type { BalanceFilters, BalanceGroup, BalanceSort, BalanceSums, GroupBy } from './agedBalanceView';
import { initialsOf } from './DebtsTable';
import { nextStepTone, tenantLabel } from './debtLabels';
import { AGING_BUCKETS } from './model';
import type { AgedBalanceRow, Money } from './model';
import { recoveryPaths } from './paths';
import { moneyText } from '../rent/labels';
import { rentPaths } from '../rent/paths';
import { ActionMenu, useGestionNavigation } from '../../locataires/kit';
import type { ActionItem } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { locatairesPaths } from '../../locataires/paths';
import { biensPaths } from '../../biens/paths';
import { reportingPaths } from '../../reporting/paths';

const FOCUS = 'hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus';

export const balanceKey = (row: AgedBalanceRow): string => `${row.partyId}|${row.leaseId}`;

const cell = (value: Money): string => (value.amount === 0 ? '—' : moneyText(value));

function groupHref(group: BalanceGroup, by: GroupBy): string | null {
  const first = group.rows[0];
  if (first === undefined) return null;
  if (by === 'mandant') return first.mandant === null ? null : reportingPaths.mandant(first.mandant.partyId);
  if (by === 'property') return first.unit === null ? null : biensPaths.immeuble(first.unit.propertyId);
  return null;
}

interface RowContext {
  asOf: string;
  shown: (column: string) => boolean;
  selection: Selection;
  writable: boolean;
  onRemind: ((row: AgedBalanceRow) => void) | null;
}

function BalanceRow({ row, asOf, shown, selection, writable, onRemind }: RowContext & { row: AgedBalanceRow }) {
  const { Link, push } = useGestionNavigation();
  const key = balanceKey(row);
  const name = tenantLabel(row.name);
  const followUp = followUpText(row, asOf);
  const actions: ActionItem[] = [
    { id: 'sheet', label: 'Voir la fiche impayé', onSelect: () => { push(recoveryPaths.debt(row.partyId, row.leaseId)); } },
    { id: 'account', label: 'Voir le compte du locataire', onSelect: () => { push(locatairesPaths.account(row.partyId)); } },
    ...(writable && onRemind ? [{ id: 'remind', label: 'Envoyer une relance', onSelect: () => { onRemind(row); } }] : []),
    ...(writable ? [{ id: 'pay', label: 'Saisir un paiement', onSelect: () => { push(rentPaths.newPayment(row.leaseId)); } }] : []),
    ...(row.followUp ? [{ id: 'case', label: `Voir le dossier ${row.followUp.number}`, onSelect: () => { push(recoveryPaths.case(row.followUp?.caseId ?? '')); } }] : []),
  ];
  const where = [row.unit?.reference, row.mandant?.name].filter(Boolean).join(' · ');

  return (
    <TableRow selected={selection.isSelected(key)}>
      <SelectCell checked={selection.isSelected(key)} onToggle={() => { selection.toggle(key); }} label={`Sélectionner ${name}, bail ${row.leaseReference}`} />
      <TableCell>
        <EntityCell
          media={<Avatar initials={initialsOf(name)} size="md" />}
          title={<Link href={locatairesPaths.account(row.partyId)} className={FOCUS}>{name}</Link>}
          subtitle={where || `Bail ${row.leaseReference}`}
        />
      </TableCell>
      {shown('total') ? <TableCell numeric className="text-fg-danger">{moneyText(row.outstanding)}</TableCell> : null}
      {shown('notDue') ? <TableCell numeric>{cell(row.notDue)}</TableCell> : null}
      {AGING_BUCKETS.map((bucket) => (shown(bucket) ? <TableCell numeric key={bucket}>{cell(row.buckets[bucket])}</TableCell> : null))}
      {shown('payment') ? <TableCell>{formatDateFr(row.lastPaymentOn)}</TableCell> : null}
      {shown('followUp') ? (
        <TableCell>
          {followUp === '' ? '—' : <Badge tone={row.reminders.lastOn === asOf || row.nextStep === null ? 'neutral' : nextStepTone[row.nextStep]}>{followUp}</Badge>}
        </TableCell>
      ) : null}
      <TableCell className="print:hidden">
        <ActionMenu label={`Plus d’actions sur ${name}, bail ${row.leaseReference}`} items={actions} />
      </TableCell>
    </TableRow>
  );
}

function SumRow({ label, sums, shown }: { label: string; sums: BalanceSums; shown: (column: string) => boolean }) {
  return (
    <TableRow total>
      <TableCell />
      <TableCell>{label}</TableCell>
      {shown('total') ? <TableCell numeric>{moneyText(sums.total)}</TableCell> : null}
      {shown('notDue') ? <TableCell numeric>{moneyText(sums.notDue)}</TableCell> : null}
      {AGING_BUCKETS.map((bucket) => (shown(bucket) ? <TableCell numeric key={bucket}>{moneyText(sums.buckets[bucket])}</TableCell> : null))}
      {shown('payment') ? <TableCell /> : null}
      {shown('followUp') ? <TableCell /> : null}
      <TableCell className="print:hidden" />
    </TableRow>
  );
}

export function AgedBalanceTable({
  groups,
  by,
  rows,
  filters,
  columns,
  asOf,
  selection,
  writable,
  onRemind,
  onSort,
}: {
  groups: readonly BalanceGroup[];
  by: GroupBy;
  rows: readonly AgedBalanceRow[];
  filters: BalanceFilters;
  columns: readonly string[];
  asOf: string;
  selection: Selection;
  writable: boolean;
  onRemind: ((row: AgedBalanceRow) => void) | null;
  onSort: (sort: BalanceSort, direction: 'asc' | 'desc') => void;
}) {
  const { Link } = useGestionNavigation();
  const shown = (column: string) => columns.includes(column);
  const sortOf = (sort: BalanceSort) => (filters.sort === sort ? filters.direction : null);
  const toggle = (sort: BalanceSort) => () => {
    const first = sort === 'tenant' ? 'asc' : 'desc';
    onSort(sort, filters.sort === sort ? (filters.direction === 'asc' ? 'desc' : 'asc') : first);
  };

  return (
    <Table density="list" aria-label="Balance âgée des locataires" scrollLabel="Balance âgée, défilement horizontal">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell sort={sortOf('tenant')} onSort={toggle('tenant')}>Locataire</SortHeaderCell>
          {shown('total') ? <SortHeaderCell numeric sort={sortOf('total')} onSort={toggle('total')}>Dette totale</SortHeaderCell> : null}
          {shown('notDue') ? <TableHeaderCell numeric>Non échu</TableHeaderCell> : null}
          {AGING_BUCKETS.map((bucket) => (shown(bucket) ? <TableHeaderCell numeric key={bucket}>{BUCKET_SHORT[bucket]}</TableHeaderCell> : null))}
          {shown('payment') ? <SortHeaderCell sort={sortOf('payment')} onSort={toggle('payment')}>Dernier paiement</SortHeaderCell> : null}
          {shown('followUp') ? <TableHeaderCell>Suivi</TableHeaderCell> : null}
          <TableHeaderCell className="print:hidden">Actions</TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {groups.map((group) => {
          const href = groupHref(group, by);
          return (
            <Fragment key={group.key}>
              {group.label === null ? null : (
                <TableRow className="bg-muted">
                  <TableCell strong colSpan={columns.length + 2}>
                    {href ? <Link href={href} className={FOCUS}>{group.label}</Link> : group.label}
                    <span className="ml-2 font-normal text-fg-subtle">{`${String(group.rows.length)} ${group.rows.length > 1 ? 'baux' : 'bail'}`}</span>
                  </TableCell>
                </TableRow>
              )}
              {group.rows.map((row) => (
                <BalanceRow key={balanceKey(row)} row={row} asOf={asOf} shown={shown} selection={selection} writable={writable} onRemind={onRemind} />
              ))}
              {group.label === null ? null : <SumRow label={`Sous-total ${group.label}`} sums={group} shown={shown} />}
            </Fragment>
          );
        })}
        <SumRow label="Total" sums={sumRows(rows)} shown={shown} />
      </TableBody>
    </Table>
  );
}
