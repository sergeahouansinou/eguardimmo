'use client';

import { Alert, Button, KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CalendarDays, CircleCheck, House, Wallet } from 'lucide-react';
import { nextStepLabel, plural } from '../../../finances/recovery/debtLabels';
import type { DebtorLease } from '../../../finances/recovery/debtModel';
import { rentPaths } from '../../../finances/rent/paths';
import { LinkButton } from '../../kit/PageHeader';
import { daysBetween, formatDateFr, todayIso } from '../../kit/dates';
import type { TenantDetail } from '../api/schemas';
import { days, exactMoney } from '../format';

function untilLabel(end: string): string {
  const left = daysBetween(todayIso(), end);
  if (left < 0) return 'Date dépassée';
  const months = Math.floor(left / 30.4375);
  return months < 1 ? `Dans ${days(left)}` : `Dans ${String(months)} mois`;
}

export interface DebtBannerProps {
  tenant: TenantDetail;
  account: DebtorLease | undefined;
  onSeeAccount: (() => void) | undefined;
  canRecordPayment: boolean;
}

export function DebtBanner({ tenant, account, onSeeAccount, canRecordPayment }: DebtBannerProps) {
  const { debt, lease } = tenant;
  if (!debt) return null;
  const facts = [
    `Échéance du ${formatDateFr(debt.oldest_due_date)} impayée`,
    account?.reminders.lastOn ? `relance envoyée le ${formatDateFr(account.reminders.lastOn)}` : null,
    account?.nextStep ? `prochaine étape : ${nextStepLabel[account.nextStep].toLowerCase()}` : null,
  ];
  return (
    <Alert tone="danger" title={`Dette de ${exactMoney(debt.amount)} depuis ${days(debt.days_late)}`}>
      <p>{facts.filter((fact) => fact !== null).join(' · ')}</p>
      <div className="mt-1.5 flex flex-wrap gap-2">
        {onSeeAccount ? (
          <Button variant="secondary" size="sm" onClick={onSeeAccount}>
            Voir le compte
          </Button>
        ) : null}
        {canRecordPayment && lease ? (
          <LinkButton href={rentPaths.newPayment(lease.id)} size="sm" icon={Wallet}>
            Enregistrer un paiement
          </LinkButton>
        ) : null}
      </div>
    </Alert>
  );
}

export function DetailKpis({ tenant }: { tenant: TenantDetail }) {
  const { debt, lease, rent, punctuality } = tenant;
  const currency = lease?.currency ?? rent?.total.currency;
  const end = lease?.departure_on ?? lease?.end_date ?? null;
  const rentDetail = rent
    ? [`${exactMoney(rent.rent)} de loyer`, rent.charges.amount > 0 ? `${exactMoney(rent.charges)} de provisions` : null, rent.vat.amount > 0 ? `${exactMoney(rent.vat)} de TVA` : null]
        .filter((part) => part !== null)
        .join(' et ')
    : 'Aucun bail en cours';
  return (
    <section aria-label="Synthèse du locataire">
      <KpiGrid>
        <KpiCard
          label="Solde du compte"
          icon={Wallet}
          tone={debt ? 'danger' : 'default'}
          value={debt ? `−${exactMoney(debt.amount)}` : currency ? exactMoney({ amount: 0, currency }) : '—'}
          detail={debt ? `Échéance du ${formatDateFr(debt.oldest_due_date)}` : 'Aucun impayé'}
        />
        <KpiCard label="Loyer charges comprises" icon={House} value={rent ? `${exactMoney(rent.total)} par mois` : '—'} detail={rentDetail} />
        <KpiCard
          label="Paiements à l’heure"
          icon={CircleCheck}
          value={punctuality.percent === null ? '—' : `${String(punctuality.percent)} %`}
          detail={punctuality.total === 0 ? 'Pas encore d’échéance' : `${plural(punctuality.on_time, 'échéance', 'échéances')} sur ${String(punctuality.total)}`}
        />
        <KpiCard
          label="Fin du bail"
          icon={CalendarDays}
          value={end ? formatDateFr(end) : '—'}
          detail={end ? untilLabel(end) : lease ? 'Aucune date de fin' : 'Aucun bail en cours'}
        />
      </KpiGrid>
    </section>
  );
}
