'use client';

import { Badge, Button, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { useInstallments } from '../../../finances/rent/hooks';
import { installmentBadge, moneyText } from '../../../finances/rent/labels';
import type { RentInstallment } from '../../../finances/rent/model';
import { rentPaths } from '../../../finances/rent/paths';
import { plural } from '../../../finances/recovery/debtLabels';
import { SectionCard } from '../../kit/ItemRow';
import { LinkButton } from '../../kit/PageHeader';
import { formatDateFr } from '../../kit/dates';
import { ListLoading, LoadError } from '../../kit/states';
import type { TenantDetail } from '../api/schemas';
import { exactMoney, monthName } from '../format';

const SHOWN = 4;

function stateOf(item: RentInstallment) {
  if (item.status === 'paid') return { label: 'Payé', tone: 'success' as const };
  if (item.isOverdue) return { label: item.status === 'partially_paid' ? 'Partiel' : 'Impayé', tone: 'danger' as const };
  return installmentBadge[item.status];
}

export interface PaymentsCardProps {
  tenant: TenantDetail;
  leaseId: string;
  canRecordPayment: boolean;
  onSeeAll: () => void;
}

export function PaymentsCard({ tenant, leaseId, canRecordPayment, onSeeAll }: PaymentsCardProps) {
  const query = useInstallments({ leaseId, perPage: 100 });
  const { installments, debt } = tenant;
  const settled = installments?.settled_on ?? {};
  const due = (query.data?.items ?? [])
    .filter((item) => item.status !== 'upcoming' && item.status !== 'cancelled')
    .sort((a, b) => b.dueDate.localeCompare(a.dueDate))
    .slice(0, SHOWN);

  const content = () => {
    if (query.isError) return <LoadError title="Les échéances n’ont pas pu être chargées" />;
    if (!query.data) return <ListLoading label="Chargement des échéances" />;
    if (due.length === 0) return <p className="py-3 text-body text-fg-subtle">Aucune échéance émise.</p>;
    return (
      <Table scrollLabel="Derniers paiements">
        <TableHead>
          <TableRow>
            <TableHeaderCell>Date</TableHeaderCell>
            <TableHeaderCell>Libellé</TableHeaderCell>
            <TableHeaderCell numeric>Montant</TableHeaderCell>
            <TableHeaderCell>État</TableHeaderCell>
          </TableRow>
        </TableHead>
        <TableBody>
          {due.map((item) => {
            const state = stateOf(item);
            return (
              <TableRow key={item.id}>
                <TableCell>{formatDateFr(settled[item.id] ?? item.dueDate)}</TableCell>
                <TableCell>{`Échéance de ${monthName(item.periodStart)}`}</TableCell>
                <TableCell numeric>{moneyText(item.total)}</TableCell>
                <TableCell>
                  <Badge tone={state.tone}>{state.label}</Badge>
                </TableCell>
              </TableRow>
            );
          })}
        </TableBody>
      </Table>
    );
  };

  return (
    <SectionCard
      id="loc-paiements"
      title="Derniers paiements"
      aside={
        <span className="flex flex-wrap items-center gap-3">
          {canRecordPayment ? (
            <LinkButton href={rentPaths.newPayment(leaseId)} variant="link" size="sm">
              Encaisser
            </LinkButton>
          ) : null}
          <Button variant="link" size="sm" onClick={onSeeAll}>
            {installments ? `Tout voir, ${String(installments.total)}` : 'Tout voir'}
          </Button>
        </span>
      }
    >
      {installments ? (
        <p className="flex flex-wrap gap-2">
          <Badge>{plural(installments.total, 'échéance', 'échéances')}</Badge>
          <Badge>{plural(installments.paid, 'payée', 'payées')}</Badge>
          {debt ? <Badge tone="danger">{`${plural(installments.unpaid, 'impayée', 'impayées')}, ${exactMoney(debt.amount)}`}</Badge> : <Badge>Aucune impayée</Badge>}
        </p>
      ) : null}
      {content()}
    </SectionCard>
  );
}
