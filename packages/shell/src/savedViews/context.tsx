'use client';

import type { ApiClient } from '@eguardimmo/api';
import { createContext, use, useMemo } from 'react';
import type { ReactNode } from 'react';

export interface SavedViewsApi {
  client: ApiClient;
  organizationId: string;
}

const SavedViewsContext = createContext<SavedViewsApi | null>(null);

export function SavedViewsProvider({ client, organizationId, children }: SavedViewsApi & { children: ReactNode }) {
  const value = useMemo(() => ({ client, organizationId }), [client, organizationId]);
  return <SavedViewsContext value={value}>{children}</SavedViewsContext>;
}

export function useSavedViewsApi(): SavedViewsApi | null {
  return use(SavedViewsContext);
}
