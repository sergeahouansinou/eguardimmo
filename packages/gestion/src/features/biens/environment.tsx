'use client';

import { createContext, use } from 'react';
import type { ReactNode } from 'react';
import type { LinkComponent } from '@eguardimmo/ui';

export interface WriteToTenantTarget {
  partyId: string;
  partyName: string;
  leases: readonly { id: string; label: string }[];
  defaultLeaseId?: string;
  label?: string;
}

export interface MandatEnvironment {
  writeToTenant?: (target: WriteToTenantTarget) => ReactNode;
}

export interface BiensEnvironment {
  Link: LinkComponent;
  pathname: string;
  push: (href: string) => void;
  mandat?: MandatEnvironment;
}

const EnvironmentContext = createContext<BiensEnvironment | null>(null);

export function BiensEnvironmentProvider({ environment, children }: { environment: BiensEnvironment; children: ReactNode }) {
  return <EnvironmentContext value={environment}>{children}</EnvironmentContext>;
}

export function useBiensEnvironment(): BiensEnvironment {
  const environment = use(EnvironmentContext);
  if (!environment) throw new Error('BiensProviders manquant autour des écrans de biens.');
  return environment;
}

export function useMandat(): MandatEnvironment | null {
  return useBiensEnvironment().mandat ?? null;
}
