'use client';

import { StatCard } from '@eguardimmo/ui';
import { StatGrid } from '../../components/Panels';
import { formatDate } from '../../lib/dates';
import { useLotLease } from '../../queries';
import { formatMoney } from '../../../../format/money';

export function LotMandatKpis({ id }: { id: string }) {
  const lease = useLotLease(id).data ?? null;
  if (lease === null) return null;
  return (
    <StatGrid>
      <StatCard compact label="Loyer charges comprises" value={formatMoney(lease.rentExcl + lease.provisions, lease.currency)}>
        <span className="text-caption text-fg-subtle">{`${formatMoney(lease.rentExcl, lease.currency)} de loyer et ${formatMoney(lease.provisions, lease.currency)} de provisions`}</span>
      </StatCard>
      <StatCard compact label="Dépôt de garantie" value={formatMoney(lease.deposit, lease.currency)}>
        <span className="text-caption text-fg-subtle">{`Détenu depuis le ${formatDate(lease.startDate)}`}</span>
      </StatCard>
    </StatGrid>
  );
}
