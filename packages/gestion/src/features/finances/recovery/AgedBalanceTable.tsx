'use client';

import { Badge, Button, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { Fragment } from 'react';
import { BUCKET_SHORT } from './AgedBalanceKpis';
import { sumRows } from './agedBalanceView';
import type { BalanceGroup, GroupBy } from './agedBalanceView';
import { actLabel, caseBadge } from './labels';
import { AGING_BUCKETS } from './model';
import type { AgedBalanceRow, Money } from './model';
import { recoveryPaths } from './paths';
import { moneyText } from '../rent/labels';
import { useGestionNavigation } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { locatairesPaths } from '../../locataires/paths';
import { biensPaths } from '../../biens/paths';
import { reportingPaths } from '../../reporting/paths';

const COLUMNS = 9;
const FOCUS = 'hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus';

const cell = (value: Money): string => (value.amount === 0 ? '—' : moneyText(value));

function groupHref(group: BalanceGroup, by: GroupBy): string | null {
  const first = group.rows[0];
  if (first === undefined) return null;
  if (by === 'mandant') return first.mandant === null ? null : reportingPaths.mandant(first.mandant.partyId);
  if (by === 'property') return first.unit === null ? null : biensPaths.immeuble(first.unit.propertyId);
  return null;
}

function FollowUp({ row }: { row: AgedBalanceRow }) {
  const { Link } = useGestionNavigation();
  if (row.followUp === null) return <span className="text-fg-subtle">Aucun dossier</span>;
  const badge = caseBadge[row.followUp.status];
  const lastAct = row.followUp.lastAct;
  return (
    <div className="flex flex-col items-start gap-0.5">
      <Link href={recoveryPaths.case(row.followUp.caseId)} className={FOCUS}>
        <Badge tone={badge.tone}>{`${row.followUp.number} · ${badge.label}`}</Badge>
      </Link>
      {lastAct ? <span className="text-caption text-fg-subtle">{`${actLabel[lastAct.type]} le ${formatDateFr(lastAct.performedOn)}`}</span> : null}
    </div>
  );
}

function RowAction({ row }: { row: AgedBalanceRow }) {
  const { Link } = useGestionNavigation();
  const href = row.followUp ? recoveryPaths.case(row.followUp.caseId) : recoveryPaths.unpaid;
  return (
    <Button variant="ghost" size="sm" asChild>
      <Link href={href}>
        {row.followUp ? 'Voir le dossier ' : 'Ouvrir un dossier '}
        <span className="sr-only">{`de ${row.name ?? 'locataire inconnu'}, bail ${row.leaseReference}`}</span>
      </Link>
    </Button>
  );
}

function BalanceRow({ row }: { row: AgedBalanceRow }) {
  const { Link } = useGestionNavigation();
  const where = [row.unit ? `${row.unit.reference} · ${row.unit.propertyName}` : null, row.mandant ? `Mandant : ${row.mandant.name ?? 'inconnu'}` : null].filter((part) => part !== null);
  return (
    <TableRow>
      <TableCell strong>
        <Link href={locatairesPaths.detail(row.partyId)} className={FOCUS}>
          {row.name ?? 'Locataire inconnu'}
        </Link>
        <span className="block text-caption font-normal text-fg-subtle">{[`Bail ${row.leaseReference}`, ...where].join(' · ')}</span>
      </TableCell>
      <TableCell numeric className="text-fg-danger">{moneyText(row.outstanding)}</TableCell>
      {AGING_BUCKETS.map((bucket) => (
        <TableCell numeric key={bucket}>{cell(row.buckets[bucket])}</TableCell>
      ))}
      <TableCell>{formatDateFr(row.lastPaymentOn)}</TableCell>
      <TableCell><FollowUp row={row} /></TableCell>
      <TableCell className="print:hidden"><RowAction row={row} /></TableCell>
    </TableRow>
  );
}

function TotalRow({ label, rows, strong }: { label: string; rows: readonly AgedBalanceRow[]; strong?: boolean }) {
  const { total, buckets } = sumRows(rows);
  return (
    <TableRow className="bg-muted">
      <TableCell strong={strong}>{label}</TableCell>
      <TableCell numeric strong>{moneyText(total)}</TableCell>
      {AGING_BUCKETS.map((bucket) => (
        <TableCell numeric strong key={bucket}>{moneyText(buckets[bucket])}</TableCell>
      ))}
      <TableCell colSpan={2} />
      <TableCell className="print:hidden" />
    </TableRow>
  );
}

export function AgedBalanceTable({ groups, by, rows }: { groups: readonly BalanceGroup[]; by: GroupBy; rows: readonly AgedBalanceRow[] }) {
  const { Link } = useGestionNavigation();
  return (
    <Table aria-label="Balance âgée des locataires" scrollLabel="Balance âgée, défilement horizontal">
      <TableHead>
        <TableRow>
          <TableHeaderCell>Locataire</TableHeaderCell>
          <TableHeaderCell numeric>Dette totale</TableHeaderCell>
          {AGING_BUCKETS.map((bucket) => (
            <TableHeaderCell numeric key={bucket}>{BUCKET_SHORT[bucket]}</TableHeaderCell>
          ))}
          <TableHeaderCell>Dernier paiement</TableHeaderCell>
          <TableHeaderCell>Suivi</TableHeaderCell>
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
                  <TableCell strong colSpan={COLUMNS}>
                    {href ? <Link href={href} className={FOCUS}>{group.label}</Link> : group.label}
                    <span className="ml-2 font-normal text-fg-subtle">{`${String(group.rows.length)} bail${group.rows.length > 1 ? 'x' : ''}`}</span>
                  </TableCell>
                </TableRow>
              )}
              {group.rows.map((row) => (
                <BalanceRow key={`${row.partyId}-${row.leaseId}`} row={row} />
              ))}
              {group.label === null ? null : <TotalRow label={`Sous-total ${group.label}`} rows={group.rows} />}
            </Fragment>
          );
        })}
        <TotalRow label="Total" rows={rows} strong />
      </TableBody>
    </Table>
  );
}
