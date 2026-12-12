'use client';

import { StatCard } from '@eguardimmo/ui';
import { StatGrid } from '../../components/Panels';
import { lotsKpis } from '../../lib/lotsKpis';
import { plural } from '../../lib/text';
import type { LotRow, LotsData } from '../../schemas/lots';
import { formatMoney } from '../../../../format/money';

export function LotsKpis({ lots, currency }: { lots: readonly LotRow[]; currency: LotsData['currency'] }) {
  const kpis = lotsKpis(lots);
  return (
    <StatGrid>
      <StatCard compact label="Lots sous mandat" value={kpis.total}>
        <span className="text-caption text-fg-subtle">{`${plural(kpis.rented, 'loué', 'loués')} · ${kpis.vacant === 0 ? 'aucun vacant' : plural(kpis.vacant, 'vacant', 'vacants')}`}</span>
      </StatCard>
      <StatCard compact label="Loyers appelés" value={kpis.rentCalled === null ? '—' : formatMoney(kpis.rentCalled, currency)}>
        <span className="text-caption text-fg-subtle">{kpis.rentCalled === null ? 'Non disponible' : 'charges comprises, par mois'}</span>
      </StatCard>
    </StatGrid>
  );
}
