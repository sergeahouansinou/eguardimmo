'use client';

import { Button, StatCard } from '@eguardimmo/ui';
import { useLeaseLookups } from './BauxParts';
import { REVISION_WINDOW_DAYS, calledPerMonth, debtTotal, endsWithinSixMonths, hasDebt, needsRevision } from './leaseRules';
import type { Lease } from './schemas';

const plural = (count: number, one: string, many: string): string => `${String(count)} ${count > 1 ? many : one}`;

export function BauxKpis({ leases, today, balanceOff, onSeeRevisions }: { leases: readonly Lease[]; today: string; balanceOff: boolean; onSeeRevisions: () => void }) {
  const lookups = useLeaseLookups();
  const running = leases.filter((lease) => lease.unsupported === undefined && (lease.status === 'en_cours' || lease.status === 'preavis') && !lease.archived);
  const furnished = running.filter((lease) => lease.furnished).length;
  const revisions = leases.filter((lease) => needsRevision(lease, today));
  const ending = leases.filter((lease) => endsWithinSixMonths(lease, today));
  const indebted = leases.filter(hasDebt);
  return (
    <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
      <StatCard compact label="Baux en cours" value={running.length}>
        {`${plural(running.length - furnished, 'vide', 'vides')}, ${plural(furnished, 'meublé', 'meublés')}${running.length > 0 ? `, ${calledPerMonth(running)} par mois` : ''}`}
      </StatCard>
      <StatCard compact label="Révisions de loyer à faire" value={revisions.length}>
        {revisions.length > 0 ? <Button variant="link" size="sm" onClick={onSeeRevisions}>Réviser</Button> : `aucune dans les ${String(REVISION_WINDOW_DAYS)} jours`}
      </StatCard>
      <StatCard compact label="Fins de bail sous 6 mois" value={ending.length}>
        {ending.length > 0 ? ending.map((lease) => lookups.tenantsOf(lease)).join(', ') : 'aucune échéance proche'}
      </StatCard>
      {balanceOff ? null : (
        <StatCard compact label="Baux avec dette" value={indebted.length} tone={indebted.length > 0 ? 'danger' : 'default'}>
          {indebted.length > 0 ? `${debtTotal(indebted)} au total` : 'aucune dette'}
        </StatCard>
      )}
    </div>
  );
}
