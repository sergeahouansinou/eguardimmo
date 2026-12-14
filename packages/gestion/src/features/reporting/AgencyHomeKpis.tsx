'use client';

import { KpiCard } from '@eguardimmo/ui';
import { CircleAlert, Wallet } from 'lucide-react';
import { StatSlot } from './HomeCards';
import { useAgencyKpis } from './hooks';
import { moneyText, plural, rateText } from './labels';
import { useFeesOverview, usePayoutsOverview } from '../finances/ownerfunds/overview/hooks';
import { currentMonth, lowerMonth } from '../finances/ownerfunds/overview/months';
import type { FeesOverview } from '../finances/ownerfunds/overview/schemas';
import { basisText } from '../finances/ownerfunds/overview/format';
import { useDebts } from '../finances/recovery/hooks';
import { formatDateFr } from '../locataires/kit/dates';

export const TOP_DEBTS = { tab: 'current', sort: 'outstanding', direction: 'desc', page: 1, perPage: 3 } as const;

export function RentKpi() {
  const kpis = useAgencyKpis();
  const label = kpis.data ? `Loyers encaissés, ${lowerMonth(kpis.data.month)}` : 'Loyers encaissés';
  return (
    <StatSlot label="Loyers encaissés" query={kpis} failure="Les loyers du mois n’ont pas pu être chargés">
      {kpis.data ? (
        <KpiCard
          label={label}
          icon={Wallet}
          value={moneyText(kpis.data.rentCollected)}
          detail={`sur ${moneyText(kpis.data.rentCalled)} appelés · ${rateText(kpis.data.collectionRateBp)}`}
        />
      ) : null}
    </StatSlot>
  );
}

function scheduleText(schedule: FeesOverview['schedule']): string {
  if (schedule?.kind !== 'percentage' || schedule.basis_points === null || schedule.matching !== schedule.total) return 'selon chaque mandat';
  const tax = schedule.tax_mode === 'incl_tax' ? 'TTC' : 'HT';
  return `${basisText(schedule.basis_points)} ${tax} des loyers encaissés`;
}

export function FeesKpi() {
  const fees = useFeesOverview({ month: currentMonth() });
  const kpis = useAgencyKpis();
  const total = fees.data?.available ? fees.data.totals.fees : null;
  if (!fees.isPending && total !== null) {
    return <KpiCard label="Honoraires du mois" value={moneyText(total)} detail={scheduleText(fees.data?.schedule ?? null)} />;
  }
  return (
    <StatSlot label="Honoraires du mois" query={{ isPending: fees.isPending || kpis.isPending, isError: kpis.isError, error: kpis.error }} failure="Les honoraires du mois n’ont pas pu être chargés">
      {kpis.data ? (
        <KpiCard label="Honoraires du mois" value={moneyText(kpis.data.feesNet)} detail={kpis.data.periodClosed ? 'hors taxes, mois clos' : 'hors taxes, mois non clos'} />
      ) : null}
    </StatSlot>
  );
}

export function PayoutsKpi() {
  const payouts = usePayoutsOverview(currentMonth());
  const toPay = payouts.data?.kpis.to_pay;
  return (
    <StatSlot label="Reversements en attente" query={payouts} failure="Les reversements n’ont pas pu être chargés">
      {toPay ? (
        <KpiCard
          label="Reversements en attente"
          value={moneyText(toPay.payable)}
          detail={`${plural(toPay.mandants, 'mandant', 'mandants')}${toPay.scheduled_on ? `, le ${formatDateFr(toPay.scheduled_on)}` : ''}`}
        />
      ) : null}
    </StatSlot>
  );
}

export function ArrearsKpi() {
  const debts = useDebts(TOP_DEBTS);
  const summary = debts.data?.summary;
  return (
    <StatSlot label="Impayés" query={debts} failure="Les impayés n’ont pas pu être chargés">
      {summary ? (
        <KpiCard
          label="Impayés"
          icon={CircleAlert}
          tone={summary.total.amount > 0 ? 'danger' : 'default'}
          value={moneyText(summary.total)}
          detail={plural(summary.tenants, 'locataire', 'locataires')}
        />
      ) : null}
    </StatSlot>
  );
}
