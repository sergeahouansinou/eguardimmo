'use client';

import { StatCard } from '@eguardimmo/ui';
import { CircleAlert, Clock } from 'lucide-react';
import { share } from './agedBalanceView';
import type { AgedBalance, AgingBucket } from './model';
import { moneyText } from '../rent/labels';

export const BUCKET_LABEL: Record<AgingBucket, string> = { '0_30': '0 à 30 jours', '31_60': '31 à 60 jours', '61_90': '61 à 90 jours', over_90: 'Plus de 90 jours' };
export const BUCKET_SHORT: Record<AgingBucket, string> = { '0_30': '0 à 30 j', '31_60': '31 à 60 j', '61_90': '61 à 90 j', over_90: 'Plus de 90 j' };

const plural = (count: number, one: string, many: string): string => `${String(count)} ${count > 1 ? many : one}`;

export function AgedBalanceKpis({ balance }: { balance: AgedBalance }) {
  const debtors = new Set(balance.rows.map((row) => row.partyId)).size;
  return (
    <section aria-label="Dette par ancienneté" className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-5">
      <StatCard compact label="Dette totale" icon={CircleAlert} tone={balance.total.amount > 0 ? 'danger' : 'default'} value={moneyText(balance.total)}>
        {debtors === 0 ? 'aucun locataire' : plural(debtors, 'locataire', 'locataires')}
      </StatCard>
      {balance.buckets.map((bucket) => (
        <StatCard compact key={bucket.bucket} label={BUCKET_LABEL[bucket.bucket]} icon={Clock} value={moneyText(bucket.outstanding)}>
          {bucket.outstanding.amount > 0 ? `${String(share(bucket.outstanding.amount, balance.total.amount))} % de la dette` : '—'}
        </StatCard>
      ))}
    </section>
  );
}
