'use client';

import { Badge, Button, EmptyState, Icon, KpiCard, KpiGrid, PageHeader } from '@eguardimmo/ui';
import { CircleAlert, Clock, FileSearch, ListChecks, Send, Wallet } from 'lucide-react';
import { useState } from 'react';
import { ActDialog } from './ActDialog';
import { CaseReceivables } from './CaseReceivables';
import { DebtSheetAside, DebtSheetActions } from './DebtSheetCards';
import { DebtTimeline } from './DebtTimeline';
import { nextStepLabel, plural, receivableName, tenantLabel } from './debtLabels';
import type { DebtorAccount, DebtorLease, DebtReceivable } from './debtModel';
import { useDebtorAccount, useRecoveryPermissions } from './hooks';
import { OpenCaseDialog } from './OpenCaseDialog';
import { recoveryPaths } from './paths';
import { ReminderDialog } from './ReminderDialog';
import type { ReminderTarget } from './ReminderDialog';
import { groupSelection } from './selection';
import type { UnpaidItem } from './model';
import { moneyText } from '../rent/labels';
import { rentPaths } from '../rent/paths';
import { ActionMenu, LinkButton, ListLoading, LoadError, useGestionNavigation } from '../../locataires/kit';
import type { ActionItem } from '../../locataires/kit';
import { formatDateFr, todayIso } from '../../locataires/kit/dates';
import { locatairesPaths } from '../../locataires/paths';
import { bauxPaths } from '../../baux/paths';

const toUnpaidItem = (account: DebtorAccount, lease: DebtorLease, item: DebtReceivable): UnpaidItem => ({
  type: item.type,
  itemId: item.itemId,
  reference: item.reference,
  leaseId: lease.leaseId,
  leaseReference: lease.leaseReference,
  partyId: account.partyId,
  partyName: account.partyName,
  periodStart: item.period?.start ?? null,
  periodEnd: item.period?.end ?? null,
  issuedOn: item.issuedOn,
  dueDate: item.dueDate,
  daysOverdue: item.daysOverdue,
  status: null,
  total: item.total,
  outstanding: item.outstanding,
  caseRef: null,
});

export function DebtSheetPage({ partyId, leaseId }: { partyId: string; leaseId: string }) {
  const account = useDebtorAccount(partyId, leaseId);
  const data = account.data;
  const lease = data?.leases[0];
  if (account.isError) return <LoadError title={account.error?.message ?? 'La fiche impayé n’a pas pu être chargée'} />;
  if (!data) return <ListLoading label="Chargement de la fiche impayé" />;
  if (!lease) return <EmptyState icon={FileSearch} title="Aucun bail à afficher" description="Ce locataire n’a pas de bail actif ou terminé correspondant." />;
  return <Sheet account={data} lease={lease} />;
}

function Sheet({ account, lease }: { account: DebtorAccount; lease: DebtorLease }) {
  const { Link, push, writeToTenant } = useGestionNavigation();
  const permissions = useRecoveryPermissions();
  const [reminding, setReminding] = useState<ReminderTarget[] | null>(null);
  const [opening, setOpening] = useState(false);
  const [recording, setRecording] = useState(false);
  const [excluded, setExcluded] = useState<ReadonlySet<string>>(new Set());

  const name = tenantLabel(account.partyName);
  const unit = lease.unit?.reference ?? lease.leaseReference;
  const owed = lease.outstanding.amount > 0;
  const days = lease.daysOverdue;
  const [first] = lease.receivables;
  const activeCase = lease.case !== null && (lease.case.status === 'open' || lease.case.status === 'in_plan') ? lease.case : null;
  const sentToday = lease.reminders.lastOn === todayIso();
  const openCase = () => { setOpening(true); };
  const canOpen = permissions.write && owed && activeCase === null;
  const selection = groupSelection(lease.receivables.filter((item) => !excluded.has(item.itemId)).map((item) => toUnpaidItem(account, lease, item)));
  const toggle = (itemId: string, checked: boolean) => {
    setExcluded((current) => {
      const next = new Set(current);
      if (checked) next.delete(itemId);
      else next.add(itemId);
      return next;
    });
  };

  const menu: ActionItem[] = [
    { id: 'account', label: 'Voir le compte du locataire', onSelect: () => { push(locatairesPaths.account(account.partyId)); } },
    { id: 'lease', label: 'Voir le bail', onSelect: () => { push(bauxPaths.detail(lease.leaseId)); } },
    ...(lease.case ? [{ id: 'case', label: `Voir le dossier ${lease.case.number}`, onSelect: () => { push(recoveryPaths.case(lease.case?.id ?? '')); } }] : []),
    ...(canOpen ? [{ id: 'open', label: 'Ouvrir un dossier de recouvrement', onSelect: openCase }] : []),
    { id: 'aged', label: 'Voir la balance âgée', onSelect: () => { push(recoveryPaths.agedBalance); } },
  ];

  const subtitle = [
    name,
    lease.mandant?.name ?? null,
    lease.oldestDueDate ? `échéance du ${formatDateFr(lease.oldestDueDate)}` : null,
    owed ? `${moneyText(lease.outstanding)} dus` : 'rien à devoir',
  ].filter((part) => part !== null).join(' · ');

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Impayés', href: recoveryPaths.unpaid }, { label: `${unit}, ${name}` }]}
        title={
          <>
            {`Impayé, ${unit}`}
            {days !== null && owed ? <Badge tone="danger">{`Impayé, ${plural(days, 'jour', 'jours')}`}</Badge> : null}
            {lease.reminders.count > 0 ? <Badge tone="warning">{plural(lease.reminders.count, 'relance', 'relances')}</Badge> : null}
          </>
        }
        subtitle={subtitle}
        actions={
          <>
            {writeToTenant?.({ partyId: account.partyId, partyName: name, leases: [{ id: lease.leaseId, label: lease.leaseReference }], defaultLeaseId: lease.leaseId })}
            {permissions.write && owed ? (
              <Button
                variant="secondary"
                onClick={() => {
                  setReminding([{ leaseId: lease.leaseId, partyId: account.partyId, name, leaseReference: lease.leaseReference, hasAccount: account.hasAccount, remindedToday: sentToday }]);
                }}
              >
                <Icon icon={Send} />
                Envoyer une relance
              </Button>
            ) : null}
            {permissions.write ? <LinkButton href={rentPaths.newPayment(lease.leaseId)} variant="primary" icon={Wallet}>Saisir un paiement</LinkButton> : null}
            <ActionMenu label="Plus d’actions sur l’impayé" items={menu} />
          </>
        }
      />
      <section aria-label="Synthèse de l’impayé">
        <KpiGrid>
          <KpiCard
            label="Reste dû"
            icon={CircleAlert}
            tone={owed ? 'danger' : 'default'}
            value={moneyText(lease.outstanding)}
            detail={lease.receivables.length === 1 && first ? receivableName(first) : plural(lease.receivables.length, 'créance', 'créances')}
          />
          <KpiCard label="Retard" icon={Clock} value={days === null ? '—' : plural(days, 'jour', 'jours')} detail={lease.oldestDueDate ? `Depuis le ${formatDateFr(lease.oldestDueDate)}` : undefined} />
          <KpiCard label="Relances envoyées" icon={Send} value={String(lease.reminders.count)} detail={lease.reminders.lastOn ? `Dernière le ${formatDateFr(lease.reminders.lastOn)}` : 'Aucune'} />
          <KpiCard label="Prochaine étape" icon={ListChecks} value={lease.nextStep === null ? '—' : nextStepLabel[lease.nextStep]} />
        </KpiGrid>
      </section>
      <div className="grid min-w-0 grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <DebtTimeline lease={lease} />
        <DebtSheetAside account={account} lease={lease} />
      </div>
      {canOpen ? <CaseReceivables receivables={lease.receivables} excluded={excluded} total={selection.ok ? selection.total : null} onToggle={toggle} onOpen={openCase} /> : null}
      <DebtSheetActions lease={lease} activeCase={activeCase} writable={permissions.write} onOpenCase={openCase} onFormalNotice={() => { setRecording(true); }} />
      <ReminderDialog targets={reminding} onClose={() => { setReminding(null); }} />
      <OpenCaseDialog open={opening} selection={selection} onClose={() => { setOpening(false); }} onOpened={() => { setOpening(false); }} />
      {activeCase ? <ActDialog caseId={activeCase.id} initialType="formal_notice" open={recording} onClose={() => { setRecording(false); }} /> : null}
    </>
  );
}
