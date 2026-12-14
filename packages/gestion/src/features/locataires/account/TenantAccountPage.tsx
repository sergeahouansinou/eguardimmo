'use client';

import { Badge, KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CalendarDays, CircleAlert, CircleCheck, Wallet } from 'lucide-react';
import { useState } from 'react';
import type { ReactNode } from 'react';
import { TenantAccountAside } from './TenantAccountAside';
import { meansLabel, plural } from '../../finances/recovery/debtLabels';
import type { DebtorAccount, DebtorLease } from '../../finances/recovery/debtModel';
import { useDebtorAccount, useRecoveryPermissions } from '../../finances/recovery/hooks';
import { ReminderDialog } from '../../finances/recovery/ReminderDialog';
import type { ReminderTarget } from '../../finances/recovery/ReminderDialog';
import { moneyText } from '../../finances/rent/labels';
import { rentPaths } from '../../finances/rent/paths';
import { LinkButton, ListLoading, LoadError, PageHeader } from '../kit';
import { formatDateFr, todayIso } from '../kit/dates';
import type { TenantAccountPageTarget } from '../kit/navigation';
import { locatairesPaths } from '../paths';

export type TenantAccountPageProps = TenantAccountPageTarget & { statement?: ReactNode; ledger: ReactNode };

const mainLease = (account: DebtorAccount): DebtorLease | undefined => account.leases.find((lease) => lease.outstanding.amount > 0) ?? account.leases[0];

function subtitleOf(account: DebtorAccount): string {
  const lease = mainLease(account);
  const unit = lease?.unit;
  return [
    account.tenantSince ? `Locataire depuis le ${formatDateFr(account.tenantSince)}` : null,
    unit ? `${unit.reference}, ${unit.address.line1}, ${[unit.address.postalCode, unit.address.city].filter(Boolean).join(' ')}` : null,
    lease?.mandant?.name ? `mandant ${lease.mandant.name}` : null,
  ]
    .filter((part) => part !== null)
    .join(' · ');
}

function AccountKpis({ account }: { account: DebtorAccount }) {
  const owed = account.balanceDue.amount > 0;
  const { lastPayment, nextInstallment, onTime } = account;
  return (
    <section aria-label="Synthèse du compte">
      <KpiGrid>
        <KpiCard
          label="Solde dû"
          icon={CircleAlert}
          tone={owed ? 'danger' : 'default'}
          value={moneyText(account.balanceDue)}
          detail={account.oldestDueDate ? `échéance du ${formatDateFr(account.oldestDueDate)}` : 'rien à devoir'}
        />
        <KpiCard
          label="Dernier paiement"
          icon={Wallet}
          value={lastPayment?.amount ? moneyText(lastPayment.amount) : '—'}
          detail={lastPayment ? `le ${formatDateFr(lastPayment.receivedOn)}${lastPayment.method ? `, ${meansLabel[lastPayment.method]}` : ''}` : 'Aucun paiement enregistré'}
        />
        <KpiCard
          label="Prochaine échéance"
          icon={CalendarDays}
          value={nextInstallment?.amount ? moneyText(nextInstallment.amount) : '—'}
          detail={nextInstallment ? `le ${formatDateFr(nextInstallment.dueDate)}` : 'Aucune échéance à venir'}
        />
        <KpiCard
          label="Paiements à l’heure"
          icon={CircleCheck}
          value={onTime.total > 0 ? `${String(Math.round((onTime.onTime / onTime.total) * 100))} %` : '—'}
          detail={onTime.total > 0 ? `${plural(onTime.onTime, 'échéance', 'échéances')} sur ${String(onTime.total)}` : 'Pas encore d’échéance'}
        />
      </KpiGrid>
    </section>
  );
}

export function TenantAccountPage({ partyId, partyName, lead, frame, statement, ledger }: TenantAccountPageProps) {
  const query = useDebtorAccount(partyId);
  const permissions = useRecoveryPermissions();
  const [reminding, setReminding] = useState<ReminderTarget[] | null>(null);
  const account = query.data;
  const lease = account ? mainLease(account) : undefined;
  const owed = account !== undefined && account.balanceDue.amount > 0;
  const days = account?.daysOverdue ?? null;

  const remind = (chosen: DebtorLease) => {
    if (!account) return;
    setReminding([
      { leaseId: chosen.leaseId, partyId, name: partyName, leaseReference: chosen.leaseReference, hasAccount: account.hasAccount, remindedToday: chosen.reminders.lastOn === todayIso() },
    ]);
  };

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Gestion' }, { label: 'Locataires', href: locatairesPaths.list }, { label: partyName, href: locatairesPaths.detail(partyId) }, { label: 'Compte et dette' }]}
        lead={lead}
        title={partyName}
        badges={account ? <Badge tone={owed ? 'danger' : 'success'}>{owed ? (days === null ? 'Impayé' : `Impayé, ${plural(days, 'jour', 'jours')}`) : 'À jour'}</Badge> : null}
        subtitle={account ? subtitleOf(account) : undefined}
        actions={
          <>
            {statement}
            {permissions.write && lease ? <LinkButton href={rentPaths.newPayment(lease.leaseId)} variant="primary" icon={Wallet}>Enregistrer un paiement</LinkButton> : null}
          </>
        }
      />
      {query.isError ? <LoadError title={query.error?.message ?? 'La situation du locataire n’a pas pu être chargée'} /> : null}
      {!account && !query.isError ? <ListLoading label="Chargement de la situation du locataire" /> : null}
      {account ? <AccountKpis account={account} /> : null}
      {frame(
        <div className={account ? 'grid min-w-0 grid-cols-1 items-start gap-3.5 xl:grid-cols-[minmax(0,1fr)_290px]' : 'min-w-0'}>
          <div className="min-w-0">{ledger}</div>
          {account ? <TenantAccountAside account={account} writable={permissions.write} onRemind={remind} /> : null}
        </div>,
        account && owed ? <Badge tone="danger">{moneyText(account.balanceDue)}</Badge> : null,
      )}
      <ReminderDialog targets={reminding} onClose={() => { setReminding(null); }} />
    </>
  );
}
