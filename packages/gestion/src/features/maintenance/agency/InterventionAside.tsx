'use client';

import { Button, Icon } from '@eguardimmo/ui';
import { Phone } from 'lucide-react';
import { mandateHref } from '../../biens/agency/rowMenu';
import { DescriptionList, SectionCard, useGestionNavigation } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { links } from '../../locataires/kit/links';
import { locatairesPaths } from '../../locataires/paths';
import { slotLabel } from '../labels';
import type { InterventionDetail, Visit } from '../model';

const linkClass = 'text-action-on-subtle underline-offset-2 hover:underline';

const UPCOMING: readonly Visit['status'][] = ['proposed', 'confirmed', 'reschedule_requested'];

const addressText = (address: NonNullable<InterventionDetail['address']>): string =>
  [address.line1, address.line2, `${address.postalCode} ${address.city}`].filter(Boolean).join(', ');

export function InterventionAside({ intervention }: { intervention: InterventionDetail }) {
  const { Link } = useGestionNavigation();
  const { unit, address, mandate, mandant, supplier, supplierContact } = intervention;
  const tenants = intervention.tenants ?? [];
  const visit = intervention.visits.filter((candidate) => UPCOMING.includes(candidate.status)).sort((a, b) => a.scheduledOn.localeCompare(b.scheduledOn))[0];
  const phone = visit?.contactPhone ?? supplierContact?.phone ?? null;
  const property = unit?.propertyName ?? intervention.property?.name ?? null;
  const reporter = intervention.reporter?.name;

  return (
    <>
      <SectionCard id="informations" title="Informations">
        <DescriptionList
          termWidth="90px"
          items={[
            {
              term: 'Bien',
              detail: unit ? <Link href={links.unit(unit.id)} className={linkClass}>{[unit.reference, property].filter(Boolean).join(' · ')}</Link> : property ? `${property} · Parties communes` : '—',
            },
            { term: 'Adresse', detail: address ? addressText(address) : '—' },
            { term: 'Mandant', detail: mandant?.name ?? '—' },
            { term: 'Mandat', detail: mandate ? <Link href={mandateHref(mandate.id)} className={linkClass}>{mandate.reference}</Link> : '—' },
            {
              term: 'Locataire',
              detail: tenants.length === 0 ? (reporter ?? '—') : (
                <span className="flex flex-col">
                  {tenants.map((tenant) => (
                    <Link key={tenant.id} href={locatairesPaths.detail(tenant.id)} className={linkClass}>{tenant.name}</Link>
                  ))}
                </span>
              ),
            },
          ]}
        />
      </SectionCard>
      <SectionCard id="intervenant" title="Intervenant">
        {supplier === null ? <p className="text-body text-fg-subtle">Non assigné.</p> : (
          <>
            <DescriptionList
              termWidth="90px"
              items={[
                { term: 'Société', detail: supplierContact?.name ?? supplier.name ?? '—' },
                { term: 'Contact', detail: visit?.contactName ?? '—' },
                { term: 'Téléphone', detail: phone ?? '—' },
                ...(supplierContact?.email ? [{ term: 'E-mail', detail: supplierContact.email }] : []),
                { term: 'Passage', detail: visit ? `${formatDateFr(visit.scheduledOn)}, ${slotLabel[visit.slot].toLowerCase()}` : '—' },
              ]}
            />
            {phone ? (
              <Button variant="secondary" size="sm" asChild className="self-start">
                <a href={`tel:${phone.replace(/[^0-9+]/g, '')}`}>
                  <Icon icon={Phone} />
                  Appeler
                </a>
              </Button>
            ) : null}
          </>
        )}
      </SectionCard>
    </>
  );
}
