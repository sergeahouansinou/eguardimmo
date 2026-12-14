'use client';

import type { Query } from '@eguardimmo/api';
import { useAfterHydration } from '@eguardimmo/shell';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { LOCATAIRES_ROOT } from '../../queryRoots';
import { useTenancySource } from './source';

export const tenancyKeys = {
  list: (query: Query) => [...LOCATAIRES_ROOT, 'tenancy', query] as const,
  detail: (partyId: string) => [...LOCATAIRES_ROOT, 'tenancy-detail', partyId] as const,
  documents: (partyId: string, leaseIds: readonly string[]) => [...LOCATAIRES_ROOT, 'tenancy-documents', partyId, leaseIds] as const,
  threads: (partyId: string, leaseId: string | null) => [...LOCATAIRES_ROOT, 'tenancy-threads', partyId, leaseId] as const,
};

function useHydratedQuery<T>(key: readonly unknown[], load: () => Promise<T>, keep = false) {
  const query = useQuery({ queryKey: key, queryFn: load, retry: false, ...(keep ? { placeholderData: keepPreviousData } : {}) });
  const state = useAfterHydration(query);
  return { ...state, refetch: () => { void query.refetch(); } };
}

export function useTenants(query: Query) {
  const source = useTenancySource();
  return useHydratedQuery(tenancyKeys.list(query), () => source.tenants(query), true);
}

export function useTenantDetail(partyId: string) {
  const source = useTenancySource();
  return useHydratedQuery(tenancyKeys.detail(partyId), () => source.tenant(partyId));
}

export function useTenantDocuments(partyId: string, leaseIds: readonly string[]) {
  const source = useTenancySource();
  return useHydratedQuery(tenancyKeys.documents(partyId, leaseIds), () => source.documents(partyId, leaseIds));
}

export function useTenantThreads(partyId: string, leaseId: string | null) {
  const source = useTenancySource();
  return useHydratedQuery(tenancyKeys.threads(partyId, leaseId), () => source.threads(partyId, leaseId));
}

export function useDebounced<T>(value: T, delayMs = 300): T {
  const [settled, setSettled] = useState(value);
  useEffect(() => {
    const timer = setTimeout(() => { setSettled(value); }, delayMs);
    return () => { clearTimeout(timer); };
  }, [value, delayMs]);
  return settled;
}
