'use client';

import { StatCard } from '@eguardimmo/ui';
import { formatMoney } from '../../format/money';
import { recoveryPaths } from '../finances/recovery/paths';
import type { DebtSummary } from './debtView';
import { LinkButton } from './kit';

const plural = (count: number, one: string, many: string): string => `${String(count)} ${count > 1 ? many : one}`;

export function TenantDebtKpi({ summary }: { summary: DebtSummary }) {
  const { count, total, oldestDays } = summary;
  const oldest = oldestDays === null ? '' : `, la plus ancienne : ${plural(oldestDays, 'jour', 'jours')}`;
  return (
    <StatCard label="Dettes en cours" tone={count > 0 ? 'danger' : 'default'} value={total ? formatMoney(total.amount, total.currency) : count > 0 ? '—' : '0'}>
      <span className="text-caption text-fg-subtle">{count === 0 ? 'Aucun locataire en dette' : `${plural(count, 'locataire', 'locataires')}${oldest}`}</span>
      {count > 0 ? (
        <span className="mt-1 self-start">
          <LinkButton href={recoveryPaths.agedBalance} variant="link" size="sm">Localiser les dettes</LinkButton>
        </span>
      ) : null}
    </StatCard>
  );
}
