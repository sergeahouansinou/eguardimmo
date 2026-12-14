'use client';

import { Avatar, Button, Icon } from '@eguardimmo/ui';
import { FileText } from 'lucide-react';
import type { ReactNode } from 'react';
import { useBiensEnvironment } from '../environment';
import { formatDate } from '../lib/dates';
import { externalPaths } from '../paths';
import type { PortfolioUnit } from './api/schemas';
import { initials, lettingLabel, roundMoney } from './format';
import { SectionCard } from './SectionCard';

function Row({ media, title, caption, href, label }: { media: ReactNode; title: string; caption: string; href: string; label: string }) {
  const { Link } = useBiensEnvironment();
  return (
    <li className="flex min-h-11 items-center gap-2 border-t border-line py-2 first:border-t-0">
      {media}
      <span className="flex min-w-0 flex-1 flex-col">
        <b className="text-body font-medium text-fg">{title}</b>
        <span className="text-caption text-fg-subtle">{caption}</span>
      </span>
      <Button variant="link" size="sm" asChild>
        <Link href={href} aria-label={label}>
          Ouvrir
        </Link>
      </Button>
    </li>
  );
}

export function UnitOccupation({ detail }: { detail: PortfolioUnit }) {
  const { Link } = useBiensEnvironment();
  const { lease, tenants, rent, unit } = detail;
  if (!lease) {
    return (
      <SectionCard title="Occupation">
        <p className="text-body text-fg-muted">Bien vacant : aucun bail en cours.</p>
        <Button variant="secondary" size="sm" asChild className="self-start">
          <Link href={externalPaths.newLease(unit.id)}>Créer un bail</Link>
        </Button>
      </SectionCard>
    );
  }
  const period = lease.end_date ? `Bail du ${formatDate(lease.start_date)} au ${formatDate(lease.end_date)}` : `Bail depuis le ${formatDate(lease.start_date)}`;
  const terms = [
    lease.letting ? lettingLabel(detail) : null,
    rent ? `${roundMoney(rent.rent)} + ${roundMoney(rent.charges)} de provisions` : 'Loyer porté par le lot principal',
    lease.departure_on ? `départ le ${formatDate(lease.departure_on)}` : null,
  ]
    .filter(Boolean)
    .join(' · ');
  return (
    <SectionCard title="Occupation">
      <ul className="flex flex-col">
        {tenants.map((tenant) => (
          <Row
            key={tenant.id}
            media={<Avatar initials={initials(tenant.display_name)} size="md" />}
            title={tenant.display_name}
            caption={`Locataire · bail ${lease.reference}`}
            href={externalPaths.tenant(tenant.id)}
            label={`Ouvrir la fiche de ${tenant.display_name}`}
          />
        ))}
        <Row
          media={
            <span className="inline-flex size-7 shrink-0 items-center justify-center rounded-md bg-action-subtle text-action-on-subtle">
              <Icon icon={FileText} />
            </span>
          }
          title={period}
          caption={terms}
          href={externalPaths.lease(lease.id)}
          label={`Ouvrir le bail ${lease.reference}`}
        />
      </ul>
    </SectionCard>
  );
}
