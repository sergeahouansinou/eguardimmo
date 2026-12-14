'use client';

import { KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CircleAlert, Clock } from 'lucide-react';
import { bucketLabel, plural, segmentLabel } from './debtLabels';
import type { DebtFilterState } from './debtFilters';
import type { DebtBucket, DebtPage, DebtSegment } from './debtModel';
import { moneyText } from '../rent/labels';
import { formatDateFr } from '../../locataires/kit/dates';

export const AGE_RANGES: Record<DebtBucket, { ageMin: string; ageMax: string }> = {
  '0_30': { ageMin: '', ageMax: '30' },
  '31_90': { ageMin: '31', ageMax: '90' },
  over_90: { ageMin: '91', ageMax: '' },
};

export function DebtKpis({ page, filters, onAge }: { page: DebtPage; filters: DebtFilterState; onAge: (range: { ageMin: string; ageMax: string }) => void }) {
  const { summary } = page;
  return (
    <section aria-label="Synthèse de la dette">
      <KpiGrid>
        <KpiCard
          label="Dette totale"
          icon={CircleAlert}
          tone={summary.total.amount > 0 ? 'danger' : 'default'}
          value={moneyText(summary.total)}
          detail={`${plural(summary.tenants, 'locataire', 'locataires')}, ${plural(summary.mandants, 'mandant', 'mandants')}`}
          onSelect={() => { onAge({ ageMin: '', ageMax: '' }); }}
        />
        {summary.buckets.map((bucket) => {
          const range = AGE_RANGES[bucket.bucket];
          return (
            <KpiCard
              key={bucket.bucket}
              label={bucketLabel[bucket.bucket]}
              icon={Clock}
              value={moneyText(bucket.outstanding)}
              detail={bucket.debts === 0 ? 'aucun dossier' : plural(bucket.debts, 'dossier', 'dossiers')}
              selected={filters.ageMin === range.ageMin && filters.ageMax === range.ageMax}
              onSelect={() => { onAge(range); }}
            />
          );
        })}
      </KpiGrid>
    </section>
  );
}

const SEGMENT_COLOR: Record<DebtSegment, string> = {
  lt_10: 'bg-warning-line',
  '10_19': 'bg-warning-fg',
  '20_30': 'bg-danger-solid',
  over_30: 'bg-danger-fg',
};

export function AgeFrieze({ page }: { page: DebtPage }) {
  const segments = page.summary.distribution.filter((segment) => segment.outstanding.amount > 0);
  const total = segments.reduce((sum, segment) => sum + segment.outstanding.amount, 0);
  const { unassigned } = page.summary;
  return (
    <section aria-label="Ancienneté de la dette" className="flex min-w-0 flex-col gap-2 rounded-lg border border-line bg-surface px-4 py-3">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <h2 className="text-block-title text-fg">Ancienneté de la dette</h2>
        <span className="text-caption text-fg-subtle">{`au ${formatDateFr(page.asOf)}`}</span>
      </div>
      <div aria-hidden="true" className="flex h-2.5 overflow-hidden rounded-full bg-muted">
        {segments.map((segment) => (
          <span key={segment.segment} className={`block h-full ${SEGMENT_COLOR[segment.segment]}`} style={{ width: `${String((segment.outstanding.amount / total) * 100)}%` }} />
        ))}
      </div>
      {segments.length === 0 ? (
        <p className="text-caption text-fg-subtle">Aucune somme échue.</p>
      ) : (
        <ul className="flex flex-wrap gap-x-4 gap-y-1 text-caption font-medium text-fg-muted">
          {segments.map((segment) => (
            <li key={segment.segment} className="inline-flex items-center gap-1.5 whitespace-nowrap">
              <span aria-hidden="true" className={`inline-block size-2.5 rounded-xs ${SEGMENT_COLOR[segment.segment]}`} />
              {`${segmentLabel[segment.segment]} · ${moneyText(segment.outstanding)}`}
            </li>
          ))}
        </ul>
      )}
      {unassigned.items > 0 ? (
        <p className="text-caption text-fg-subtle">{`${plural(unassigned.items, 'créance sans locataire rattaché', 'créances sans locataire rattaché')}, pour ${moneyText(unassigned.outstanding)} : comptée${unassigned.items > 1 ? 's' : ''} dans la dette totale, sans ligne.`}</p>
      ) : null}
    </section>
  );
}
