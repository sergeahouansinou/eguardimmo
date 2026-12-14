'use client';

import { Button, KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CircleCheck, Percent, ReceiptText, ShieldCheck } from 'lucide-react';
import { use } from 'react';
import { useBiensEnvironment } from '../environment';
import { formatDate } from '../lib/dates';
import { plural } from '../lib/text';
import { externalPaths } from '../paths';
import type { PortfolioUnit } from './api/schemas';
import { FicheTabContext } from './fichePanels';
import type { FicheTab } from './fichePanels';
import { feeDetail, feeValue, monthName, roundMoney } from './format';
import { usePortfolioUnit } from './hooks';
import { SectionCard } from './SectionCard';
import { UnitCharacteristics } from './UnitCharacteristics';
import { RecentInterventions } from './UnitInterventions';
import { UnitOccupation } from './UnitOccupation';
import { RecentPayments } from './UnitPayments';

function rentDetail(rent: NonNullable<PortfolioUnit['rent']>): string {
  const vat = rent.vat.amount > 0 ? ` et ${roundMoney(rent.vat)} de TVA` : '';
  return `${roundMoney(rent.rent)} de loyer et ${roundMoney(rent.charges)} de provisions${vat}`;
}

function depositDetail({ rent, lease }: PortfolioUnit, held: NonNullable<PortfolioUnit['deposit_held']>): string {
  if (lease && !lease.is_main_unit) return 'Porté par le lot principal';
  const due = rent?.deposit;
  if (!due || due.amount === 0) return 'Aucun dépôt prévu au bail';
  if (held.amount >= due.amount) return 'Conforme au bail';
  return `${roundMoney(due)} prévus au bail`;
}

function Kpis({ detail }: { detail: PortfolioUnit }) {
  const { rent, month, mandate, deposit_held: held } = detail;
  const paidOn = month.last_payment_on;
  const paidDetail =
    paidOn === null ? 'Aucun règlement enregistré' : paidOn.startsWith(month.month.slice(0, 7)) ? `Payé le ${formatDate(paidOn)}` : `Dernier règlement le ${formatDate(paidOn)}`;
  const fee = mandate ? feeValue(mandate.fee) : null;
  return (
    <KpiGrid>
      <KpiCard icon={ReceiptText} label="Loyer charges comprises" value={rent ? roundMoney(rent.total) : '—'} detail={rent ? rentDetail(rent) : 'Aucun loyer en cours'} />
      <KpiCard icon={CircleCheck} label={`Encaissé en ${monthName(month.month)}`} value={roundMoney(month.collected)} detail={paidDetail} />
      <KpiCard icon={Percent} label="Honoraires du mandat" value={fee ?? '—'} detail={mandate && fee ? feeDetail(mandate.fee) : 'Aucun honoraire au mandat'} />
      <KpiCard icon={ShieldCheck} label="Dépôt de garantie" value={held ? roundMoney(held) : '—'} detail={held ? depositDetail(detail, held) : detail.lease ? 'Porté par le lot principal' : 'Aucun bail en cours'} />
    </KpiGrid>
  );
}

function SeeAll({ tab, count, what }: { tab: FicheTab; count: number; what: string }) {
  const select = use(FicheTabContext);
  if (!select || count === 0) return null;
  return (
    <Button variant="link" size="sm" aria-label={`Tout voir : ${plural(count, what)}`} onClick={() => { select(tab); }}>
      {`Tout voir, ${String(count)}`}
    </Button>
  );
}

function Summary({ detail }: { detail: PortfolioUnit }) {
  const { Link } = useBiensEnvironment();
  const { lease, counts, unit } = detail;
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <Kpis detail={detail} />
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <UnitCharacteristics detail={detail} />
        <UnitOccupation detail={detail} />
      </div>
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <SectionCard title="Derniers encaissements" action={<SeeAll tab="payments" count={counts.payments} what="encaissement" />}>
          {lease?.is_main_unit ? (
            <RecentPayments leaseId={lease.id} />
          ) : lease ? (
            <p className="text-body text-fg-muted">Les encaissements de ce bail sont suivis sur le lot principal.</p>
          ) : (
            <p className="text-body text-fg-muted">
              {'Aucun bail en cours. '}
              <Link href={externalPaths.newLease(unit.id)} className="font-medium text-action-on-subtle hover:underline">
                Créer un bail
              </Link>
            </p>
          )}
        </SectionCard>
        <SectionCard title="Interventions" action={<SeeAll tab="interventions" count={counts.interventions} what="intervention" />}>
          <RecentInterventions unitId={unit.id} />
        </SectionCard>
      </div>
    </div>
  );
}

export function AgencyUnitSummary({ id }: { id: string }) {
  const unit = usePortfolioUnit(id);
  return unit.data ? <Summary detail={unit.data} /> : null;
}
