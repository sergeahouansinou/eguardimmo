'use client';

import { Alert, Badge, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { CursorPager, useCursorPages } from '../../finances/rent/CursorPager';
import { useInstallments, usePayments } from '../../finances/rent/hooks';
import { methodLabel, paymentBadge } from '../../finances/rent/labels';
import type { RentInstallment, RentPayment } from '../../finances/rent/model';
import { ErrorPanel, SkeletonRows } from '../components/QueryState';
import { formatDate } from '../lib/dates';
import { plural } from '../lib/text';
import { exactMoney, monthName } from './format';

const INSTALLMENTS = 100;
const RECENT = 3;
const PAGE = 25;

export function paymentLabel(payment: RentPayment, installments: readonly RentInstallment[]): string {
  const lines = payment.allocations ?? [];
  const covered = lines.flatMap((line) => installments.filter((item) => item.id === line.installmentId));
  const [only] = covered;
  if (lines.length === 1 && only) {
    const month = monthName(only.periodStart);
    const lead = /^[aeiouyéè]/i.test(month) ? 'd’' : 'de ';
    const year = only.periodStart.slice(0, 4) === payment.receivedOn.slice(0, 4) ? '' : ` ${only.periodStart.slice(0, 4)}`;
    return `Échéance ${lead}${month}${year}`;
  }
  if (lines.length > 1) return `Règlement de ${plural(lines.length, 'échéance')}`;
  return payment.reference ?? 'Règlement non imputé';
}

function PaymentTable({ rows, installments, withStatus }: { rows: readonly RentPayment[]; installments: readonly RentInstallment[]; withStatus: boolean }) {
  return (
    <Table scrollLabel="Encaissements du bail">
      <TableHead>
        <TableRow>
          <TableHeaderCell>Date</TableHeaderCell>
          <TableHeaderCell>Libellé</TableHeaderCell>
          <TableHeaderCell>Mode</TableHeaderCell>
          <TableHeaderCell numeric>Montant</TableHeaderCell>
          {withStatus ? <TableHeaderCell>État</TableHeaderCell> : null}
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((payment) => (
          <TableRow key={payment.id}>
            <TableCell>{formatDate(payment.receivedOn)}</TableCell>
            <TableCell>{paymentLabel(payment, installments)}</TableCell>
            <TableCell>{methodLabel[payment.method]}</TableCell>
            <TableCell numeric>{exactMoney(payment.amount)}</TableCell>
            {withStatus ? (
              <TableCell>
                <Badge tone={paymentBadge[payment.status].tone}>{paymentBadge[payment.status].label}</Badge>
              </TableCell>
            ) : null}
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}

const unavailableLabels = 'Les mois réglés n’ont pas pu être chargés : les libellés reprennent la référence du règlement.';

export function RecentPayments({ leaseId }: { leaseId: string }) {
  const payments = usePayments({ leaseId, perPage: PAGE });
  const installments = useInstallments({ leaseId, perPage: INSTALLMENTS });
  if (payments.isError) return <ErrorPanel title="Les encaissements n’ont pas pu être chargés" />;
  if (!payments.data) return <SkeletonRows rows={3} label="Chargement des encaissements" />;
  const rows = payments.data.items.filter((payment) => payment.status === 'recorded').slice(0, RECENT);
  if (rows.length === 0) return <p className="text-body text-fg-muted">Aucun encaissement pour ce bail.</p>;
  return (
    <>
      <PaymentTable rows={rows} installments={installments.data?.items ?? []} withStatus={false} />
      {installments.isError ? <p className="text-caption text-fg-subtle">{unavailableLabels}</p> : null}
    </>
  );
}

export function AllPayments({ leaseId }: { leaseId: string }) {
  const pages = useCursorPages();
  const payments = usePayments({ leaseId, perPage: PAGE, cursor: pages.cursor });
  const installments = useInstallments({ leaseId, perPage: INSTALLMENTS });
  if (payments.isError) return <ErrorPanel title="Les encaissements n’ont pas pu être chargés" />;
  if (!payments.data) return <SkeletonRows rows={5} label="Chargement des encaissements" />;
  if (payments.data.items.length === 0 && pages.page === 1) return <p className="text-body text-fg-muted">Aucun encaissement pour ce bail.</p>;
  return (
    <>
      {installments.isError ? <Alert tone="info">{unavailableLabels}</Alert> : null}
      <PaymentTable rows={payments.data.items} installments={installments.data?.items ?? []} withStatus />
      <CursorPager pages={pages} nextCursor={payments.data.nextCursor} label="Pagination des encaissements" />
    </>
  );
}
