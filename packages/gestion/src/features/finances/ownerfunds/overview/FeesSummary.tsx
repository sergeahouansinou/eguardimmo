'use client';

import { Card, KpiCard, KpiGrid } from '@eguardimmo/ui';
import { ownerFundsPaths } from '../paths';
import { plural } from '../labels';
import { LedgerLines, useGestionNavigation } from '../../../locataires/kit';
import { basisText, dashMoney, taxText } from './format';
import type { FeesOverview } from './schemas';

const BASE_TEXT = { rent: 'Loyers encaissés', rent_and_charges: 'Loyers et charges encaissés' } as const;

export function scheduleRate(schedule: FeesOverview['schedule']): string | null {
  if (!schedule) return null;
  if (schedule.basis_points === null) return null;
  return `${basisText(schedule.basis_points)} ${schedule.tax_mode === 'incl_tax' ? 'TTC' : 'HT'}`;
}

export function FeesKpis({ overview, period }: { overview: FeesOverview; period: string }) {
  const rate = scheduleRate(overview.schedule);
  const { totals } = overview;
  return (
    <KpiGrid>
      <KpiCard label={`Honoraires ${period}`} value={dashMoney(totals.fees)} detail={rate ? `TTC, ${rate} des loyers encaissés` : 'Toutes taxes comprises'} />
      <KpiCard label="Honoraires hors taxe" value={dashMoney(totals.fees_net)} detail={`TVA ${taxText(overview.tax_rate_pcm)} : ${dashMoney(totals.fees_tax)}`} />
      <KpiCard label="À prélever après encaissement" value={dashMoney(totals.fees_on_uncollected)} detail={plural(totals.uncollected_units, 'lot non encaissé', 'lots non encaissés')} />
      <KpiCard label="Loyers encaissés" value={dashMoney(totals.collected)} detail={`${plural(totals.mandants, 'mandant', 'mandants')}, ${plural(totals.units, 'lot', 'lots')}`} />
    </KpiGrid>
  );
}

export function FeesSideCards({ overview, month }: { overview: FeesOverview; month: string }) {
  const { Link } = useGestionNavigation();
  const { schedule, totals } = overview;
  const rate = scheduleRate(schedule);
  return (
    <div className="grid grid-cols-1 items-start gap-3 md:grid-cols-2">
      <Card role="region" aria-label="Barème appliqué" className="gap-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2 className="text-block-title text-fg">Barème appliqué</h2>
          <Link href={ownerFundsPaths.simulation} className="text-body text-action-on-subtle underline-offset-2 hover:underline">Modifier</Link>
        </div>
        {schedule ? (
          <LedgerLines
            lines={[
              { label: 'Gestion courante', value: rate ? `${rate} des loyers` : 'Forfait mensuel' },
              { label: 'Base de calcul', value: schedule.base ? BASE_TEXT[schedule.base] : 'Non renseignée' },
              { label: 'Prélèvement', value: 'Au reversement' },
              { label: 'Mandats', value: `${String(schedule.matching)} sur ${String(schedule.total)} au même barème` },
            ]}
          />
        ) : (
          <p className="text-body text-fg-subtle">Aucun barème sur cette période.</p>
        )}
      </Card>
      <Card role="region" aria-label={`Ventilation, ${month}`} className="gap-3">
        <h2 className="text-block-title text-fg">{`Ventilation, ${month}`}</h2>
        <LedgerLines
          lines={[
            { label: 'Honoraires HT', value: dashMoney(totals.fees_net) },
            { label: `TVA ${taxText(overview.tax_rate_pcm)}`, value: dashMoney(totals.fees_tax) },
          ]}
          total={{ label: 'Honoraires TTC', value: dashMoney(totals.fees) }}
        />
      </Card>
    </div>
  );
}
