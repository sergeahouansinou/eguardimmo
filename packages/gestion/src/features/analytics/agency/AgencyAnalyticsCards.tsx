'use client';

import { Button, Card, KpiCard, KpiGrid } from '@eguardimmo/ui';
import { Banknote, Clock, Percent, Receipt } from 'lucide-react';
import { formatMoney } from '../../../format/money';
import { plural } from '../../biens/lib/text';
import { useGestionNavigation } from '../../locataires/kit';
import { MonthlyBars } from '../MonthlyBars';
import { analyticsPaths } from '../paths';
import { monthLabel } from '../period';
import { percentLabel } from './model';
import type { AgencyAnalytics } from './schemas';

const money = (value: AgencyAnalytics['kpis']['expenses']): string => formatMoney(value.amount, value.currency);

export function AgencyKpis({ kpis }: { kpis: AgencyAnalytics['kpis'] }) {
  const { reletting } = kpis;
  return (
    <KpiGrid>
      <KpiCard label="Loyers encaissés" icon={Banknote} value={money(kpis.rent_collected)} detail={kpis.rent_collected_change_bp === null ? 'sans comparaison sur un an' : `${percentLabel(kpis.rent_collected_change_bp, { signed: true })} sur un an`} />
      <KpiCard label="Dépenses" icon={Receipt} value={money(kpis.expenses)} detail={kpis.expense_ratio_bp === null ? 'hors honoraires' : `${percentLabel(kpis.expense_ratio_bp)} des loyers, hors honoraires`} />
      <KpiCard label="Taux de recouvrement" icon={Percent} value={kpis.collection_rate_bp === null ? '—' : percentLabel(kpis.collection_rate_bp)} detail={`${money(kpis.outstanding)} dus à ce jour`} />
      <KpiCard
        label="Délai moyen de relocation"
        icon={Clock}
        value={reletting.average_days === null ? '—' : plural(reletting.average_days, 'jour')}
        detail={reletting.count === 0 ? 'aucune relocation sur la période' : `sur ${plural(reletting.count, 'relocation')}`}
      />
    </KpiGrid>
  );
}

export function RevenueChartCard({ analytics }: { analytics: AgencyAnalytics }) {
  const { months, currency } = analytics;
  return (
    <Card className="min-w-0 gap-2">
      <h2 className="text-block-title text-fg">Revenus et dépenses</h2>
      <MonthlyBars
        idPrefix="agency-revenue-chart"
        title="Loyers encaissés et dépenses par mois"
        summary={months.map((month) => `${monthLabel(month.month)} : ${money(month.rent_collected)} encaissés, ${money(month.expenses)} de dépenses`).join(' ; ')}
        months={months.map((month) => month.month)}
        currency={currency}
        series={[
          { label: 'Loyers encaissés', values: months.map((month) => month.rent_collected.amount), hatched: false },
          { label: 'Dépenses', values: months.map((month) => month.expenses.amount), hatched: true },
        ]}
      />
    </Card>
  );
}

const RADIUS = 42;
const CIRCUMFERENCE = 2 * Math.PI * RADIUS;

export function OccupancyRingCard({ occupancy }: { occupancy: AgencyAnalytics['occupancy'] }) {
  const { Link } = useGestionNavigation();
  const rate = occupancy.rate_bp;
  const label = rate === null ? 'Aucun lot sous mandat' : `${percentLabel(rate)} loués`;
  return (
    <Card className="min-w-0 gap-2">
      <div className="flex items-center justify-between gap-2">
        <h2 className="text-block-title text-fg">Occupation</h2>
        <Button asChild variant="secondary" size="sm">
          <Link href={analyticsPaths.occupancy}>Détail</Link>
        </Button>
      </div>
      <svg viewBox="0 0 100 100" role="img" aria-label={label} className="mx-auto size-40">
        <circle cx="50" cy="50" r={RADIUS} fill="none" strokeWidth="10" className="stroke-line" />
        {rate === null || rate === 0 ? null : (
          <circle cx="50" cy="50" r={RADIUS} fill="none" strokeWidth="10" className="stroke-action" strokeDasharray={`${String((CIRCUMFERENCE * rate) / 10_000)} ${String(CIRCUMFERENCE)}`} transform="rotate(-90 50 50)" />
        )}
        <text x="50" y="49" textAnchor="middle" className="fill-fg text-[15px] font-semibold">{rate === null ? '—' : percentLabel(rate)}</text>
        <text x="50" y="63" textAnchor="middle" className="fill-fg-muted text-[9px]">loués</text>
      </svg>
      <ul className="flex flex-col gap-1 text-body text-fg-muted">
        <li>{plural(occupancy.occupied, 'lot occupé', 'lots occupés')}</li>
        <li>{`${String(occupancy.notice)} en préavis`}</li>
        <li>{plural(occupancy.vacant, 'vacant')}</li>
      </ul>
    </Card>
  );
}
