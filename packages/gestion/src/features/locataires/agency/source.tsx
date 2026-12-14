'use client';

import { useOrganizationSession } from '@eguardimmo/shell';
import { createContext, use, useMemo } from 'react';
import type { ReactNode } from 'react';
import { createTenancySource } from './api/tenancySource';
import type { TenancySource } from './api/tenancySource';

const TenancyContext = createContext<TenancySource | null>(null);

export function AgencyTenancyProvider({ children }: { children: ReactNode }) {
  const session = useOrganizationSession();
  const source = useMemo(
    () => (session ? createTenancySource({ client: session.client, organizationId: session.organization.organization }) : null),
    [session],
  );
  if (!source) throw new Error('AgencyTenancyProvider exige une session d’organisation ouverte par OrganizationGate.');
  return <TenancyContext value={source}>{children}</TenancyContext>;
}

export function useTenancySource(): TenancySource {
  const source = use(TenancyContext);
  if (!source) throw new Error('AgencyTenancyProvider manquant autour des écrans de locataires de l’agence.');
  return source;
}
