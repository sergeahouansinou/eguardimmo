'use client';

import { Select, StatCard } from '@eguardimmo/ui';
import { formatMoney, percent } from '../../format/money';
import { QueryState } from '../orgapi/QueryState';
import { todayIn } from '../orgapi/zone';
import { useAnalyticsRetry, useOccupancy, useRevenueExpenses } from './hooks';
import type { Occupancy, RevenueExpenses } from './model';
import { monthOf, monthsBetween, percentOfBp, shiftMonth } from './period';
import { usePeriod } from './usePeriod';

export const PERIOD_CHOICES = [3, 6, 12, 24] as const;

const periodOptions = PERIOD_CHOICES.map((months) => ({ value: String(months), label: `${String(months)} derniers mois` }));

const rentOf = (data: RevenueExpenses): number => data.months.reduce((sum, month) => sum + month.revenue.rent.amount, 0);

function RevenueCards({ data }: { data: RevenueExpenses }) {
  const rent = rentOf(data);
  const share = rent > 0 ? `${String(percent(data.totals.expenses.amount, rent))} % des loyers` : null;
  return (
    <>
      <StatCard label="Loyers encaissés" value={formatMoney(rent, data.currency)} />
      <StatCard label="Dépenses" value={formatMoney(data.totals.expenses.amount, data.currency)}>
        {share === null ? null : <span className="text-caption text-fg-subtle">{share}</span>}
      </StatCard>
    </>
  );
}

function OccupancyCard({ data }: { data: Occupancy }) {
  const latest = data.summary.at(-1);
  return (
    <StatCard label="Taux d’occupation" value={latest === undefined || latest.occupancyRateBp === null ? '—' : percentOfBp(latest.occupancyRateBp)}>
      {latest === undefined ? null : (
        <span className="text-caption text-fg-subtle">{`${String(latest.occupied)} lots occupés · ${String(latest.notice)} en préavis · ${String(latest.vacant)} vacants`}</span>
      )}
    </StatCard>
  );
}

export function AnalyticsKpis() {
  const period = usePeriod();
  const retry = useAnalyticsRetry();
  const revenue = useRevenueExpenses(period.period);
  const occupancy = useOccupancy(period.period);
  const zone = period.timezone.data;
  const currentMonth = zone === undefined ? null : monthOf(todayIn(zone));
  const chosen = period.initial.toMonth === currentMonth ? String(monthsBetween(period.initial.fromMonth, period.initial.toMonth)) : '';

  return (
    <section aria-label="Indicateurs du portefeuille" className="flex min-w-0 flex-col gap-3">
      <div className="max-w-xs">
        <Select
          label="Période"
          placeholder="Période"
          options={periodOptions}
          value={chosen}
          disabled={currentMonth === null}
          onValueChange={(value) => {
            if (currentMonth === null) return;
            const months = PERIOD_CHOICES.find((choice) => String(choice) === value);
            if (months !== undefined) period.apply({ fromMonth: shiftMonth(currentMonth, 1 - months), toMonth: currentMonth });
          }}
        />
      </div>
      <QueryState query={revenue} label="Chargement des revenus et dépenses" title="Impossible de charger les revenus et dépenses" onRetry={retry} />
      <QueryState query={occupancy} label="Chargement de l’occupation" title="Impossible de charger l’occupation" onRetry={retry} />
      {revenue.data === undefined && occupancy.data === undefined ? null : (
        <div className="grid min-w-0 grid-cols-1 gap-2 sm:grid-cols-2 lg:grid-cols-3">
          {revenue.data === undefined ? null : <RevenueCards data={revenue.data} />}
          {occupancy.data === undefined ? null : <OccupancyCard data={occupancy.data} />}
        </div>
      )}
    </section>
  );
}
