'use client';

import { KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CircleAlert, Clock } from 'lucide-react';
import { ALL, share, trancheLabel } from './agedBalanceView';
import type { Tranche } from './agedBalanceView';
import { plural } from './debtLabels';
import type { AgedBalance, AgingBucket } from './model';
import { moneyText } from '../rent/labels';

const CARDS: readonly { tranche: '0_30' | '31_90' | 'over_90'; buckets: readonly AgingBucket[] }[] = [
  { tranche: '0_30', buckets: ['0_30'] },
  { tranche: '31_90', buckets: ['31_60', '61_90'] },
  { tranche: 'over_90', buckets: ['over_90'] },
];

export function AgedBalanceKpis({ balance, tranche, onTranche }: { balance: AgedBalance; tranche: Tranche; onTranche: (tranche: Tranche) => void }) {
  const debtors = new Set(balance.rows.map((row) => row.partyId)).size;
  const total = balance.total.amount;
  return (
    <section aria-label="Dette par ancienneté">
      <KpiGrid>
        <KpiCard
          label="Dette totale"
          icon={CircleAlert}
          tone={total > 0 ? 'danger' : 'default'}
          value={moneyText(balance.total)}
          detail={debtors === 0 ? 'aucun locataire' : plural(debtors, 'locataire', 'locataires')}
          onSelect={() => { onTranche(ALL); }}
        />
        {CARDS.map((card) => {
          const amount = balance.buckets.filter((bucket) => card.buckets.includes(bucket.bucket)).reduce((sum, bucket) => sum + bucket.outstanding.amount, 0);
          return (
            <KpiCard
              key={card.tranche}
              label={trancheLabel[card.tranche]}
              icon={Clock}
              value={moneyText({ amount, currency: balance.total.currency })}
              detail={amount > 0 ? `${String(share(amount, total))} % de la dette` : '—'}
              selected={tranche === card.tranche}
              onSelect={() => { onTranche(tranche === card.tranche ? ALL : card.tranche); }}
            />
          );
        })}
      </KpiGrid>
    </section>
  );
}
