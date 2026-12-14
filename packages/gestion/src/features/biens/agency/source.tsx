'use client';

import { useOrganizationSession } from '@eguardimmo/shell';
import { createContext, use, useMemo } from 'react';
import type { ReactNode } from 'react';
import { createPortfolioSource } from './api/portfolioSource';
import type { PortfolioSource } from './api/portfolioSource';

const PortfolioContext = createContext<PortfolioSource | null>(null);

export function PortfolioSourceProvider({ source, children }: { source: PortfolioSource; children: ReactNode }) {
  return <PortfolioContext value={source}>{children}</PortfolioContext>;
}

export function AgencyPortfolioProvider({ children }: { children: ReactNode }) {
  const session = useOrganizationSession();
  const source = useMemo(
    () => (session ? createPortfolioSource({ client: session.client, organizationId: session.organization.organization }) : null),
    [session],
  );
  if (!source) throw new Error('AgencyPortfolioProvider exige une session d’organisation ouverte par OrganizationGate.');
  return <PortfolioSourceProvider source={source}>{children}</PortfolioSourceProvider>;
}

export function usePortfolioSource(): PortfolioSource {
  const source = use(PortfolioContext);
  if (!source) throw new Error('AgencyPortfolioProvider manquant autour des écrans de biens de l’agence.');
  return source;
}
