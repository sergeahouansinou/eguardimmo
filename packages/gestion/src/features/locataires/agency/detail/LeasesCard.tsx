'use client';

import { Button } from '@eguardimmo/ui';
import type { Tone } from '@eguardimmo/shell';
import { FilePenLine, ShieldCheck } from 'lucide-react';
import { bauxPaths } from '../../../baux/paths';
import { ItemRow, SectionCard } from '../../kit/ItemRow';
import { LinkButton } from '../../kit/PageHeader';
import { formatDateFr } from '../../kit/dates';
import type { TenantDetail, TenantLease } from '../api/schemas';
import { exactMoney, letting } from '../format';

const stateBadge: Record<TenantLease['state'], { label: string; tone: Tone }> = {
  up_to_date: { label: 'En cours', tone: 'success' },
  late: { label: 'Loyer en retard', tone: 'danger' },
  notice: { label: 'Préavis', tone: 'warning' },
  upcoming: { label: 'À venir', tone: 'info' },
  ended: { label: 'Terminé', tone: 'neutral' },
  draft: { label: 'Brouillon', tone: 'neutral' },
};

function leaseTitle(lease: TenantLease): string {
  return lease.unit ? `${lease.unit.reference}, ${lease.unit.address.line1}` : lease.reference;
}

function leaseDetail(lease: TenantLease): string {
  return [
    lease.letting ? `Location ${letting[lease.letting].toLowerCase()}` : null,
    lease.end_date ? `${formatDateFr(lease.start_date)} au ${formatDateFr(lease.end_date)}` : `depuis le ${formatDateFr(lease.start_date)}`,
    lease.rent ? `${exactMoney(lease.rent.total)} CC` : null,
  ]
    .filter((part) => part !== null)
    .join(' · ');
}

export function LeasesCard({ tenant, onSeeAll }: { tenant: TenantDetail; onSeeAll?: () => void }) {
  return (
    <SectionCard
      id="loc-baux"
      title={onSeeAll ? 'Bail' : 'Baux'}
      aside={
        onSeeAll ? (
          <Button variant="link" size="sm" onClick={onSeeAll}>
            {`Tout voir, ${String(tenant.counts.leases)}`}
          </Button>
        ) : null
      }
    >
      {tenant.leases.length === 0 ? (
        <p className="py-3 text-body text-fg-subtle">Aucun bail pour ce locataire.</p>
      ) : (
        <ul>
          {tenant.leases.slice(0, onSeeAll ? 1 : undefined).map((lease) => (
            <ItemRow
              key={lease.id}
              icon={FilePenLine}
              tone={stateBadge[lease.state].tone}
              title={leaseTitle(lease)}
              detail={leaseDetail(lease)}
              badge={stateBadge[lease.state]}
              trailing={
                <LinkButton href={bauxPaths.detail(lease.id)} variant="link" size="sm">
                  Ouvrir
                </LinkButton>
              }
            />
          ))}
        </ul>
      )}
    </SectionCard>
  );
}

export function GuarantorsCard({ tenant }: { tenant: TenantDetail }) {
  const guarantors = tenant.leases.find((lease) => lease.id === tenant.lease?.id)?.guarantors ?? [];
  if (guarantors.length === 0) return null;
  return (
    <SectionCard id="loc-garants" title="Garants du bail en cours">
      <ul>
        {guarantors.map((guarantor) => (
          <ItemRow key={guarantor.id} icon={ShieldCheck} title={guarantor.display_name} />
        ))}
      </ul>
    </SectionCard>
  );
}
