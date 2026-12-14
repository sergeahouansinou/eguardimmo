'use client';

import { DescriptionList } from '../../kit/DescriptionList';
import { SectionCard } from '../../kit/ItemRow';
import { LinkButton } from '../../kit/PageHeader';
import { locatairesPaths } from '../../paths';
import type { TenantDetail } from '../api/schemas';
import { unitTitle } from '../format';

export function addressLine(address: TenantDetail['address']): string | null {
  if (!address) return null;
  const line = [address.line1, address.line2, [address.postal_code, address.city].filter(Boolean).join(' ')].filter(Boolean).join(', ');
  return line === '' ? null : line;
}

export function ContactCard({ tenant }: { tenant: TenantDetail }) {
  return (
    <SectionCard
      id="loc-coordonnees"
      title="Coordonnées"
      aside={
        <LinkButton href={locatairesPaths.edit(tenant.id)} variant="link" size="sm">
          Modifier
        </LinkButton>
      }
    >
      <DescriptionList
        termWidth="90px"
        items={[
          { term: 'Mobile', detail: tenant.phone ?? '—' },
          { term: 'E-mail', detail: tenant.email ?? '—' },
          { term: 'Logement', detail: tenant.unit ? unitTitle(tenant) : '—' },
          { term: 'Mandant', detail: tenant.mandant?.display_name ?? '—' },
          { term: 'Adresse', detail: addressLine(tenant.address) ?? '—' },
          { term: 'Banque', detail: tenant.iban_last4 ? `IBAN •••• ${tenant.iban_last4}` : '—' },
        ]}
      />
    </SectionCard>
  );
}
