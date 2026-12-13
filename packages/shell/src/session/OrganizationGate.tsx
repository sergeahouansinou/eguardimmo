'use client';

import { ApiError, createApiClient, listOrganizations } from '@eguardimmo/api';
import type { ApiClient, OrganizationProfile } from '@eguardimmo/api';
import { Alert, Button, Spinner } from '@eguardimmo/ui';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { createContext, use, useCallback, useEffect, useMemo, useState } from 'react';
import type { ReactNode } from 'react';
import { chooseOrganization, forgetOrganizationParam, rememberOrganization, requestedOrganization } from './organizationChoice';

export interface OrganizationSession {
  client: ApiClient;
  organization: OrganizationProfile;
}

const SessionContext = createContext<OrganizationSession | null>(null);

export function useOrganizationSession(): OrganizationSession | null {
  return use(SessionContext);
}

export interface OrganizationSwitcher {
  organizations: readonly OrganizationProfile[];
  current: string;
  switchTo: (organization: string) => void;
}

const SwitcherContext = createContext<OrganizationSwitcher | null>(null);

export function useOrganizationSwitcher(): OrganizationSwitcher | null {
  return use(SwitcherContext);
}

export interface OrganizationGateProps {
  apiUrl: string;
  authUrl: string | undefined;
  kind: OrganizationProfile['kind'];
  children: ReactNode;
}

function signInHref(authUrl: string | undefined): string | null {
  if (!authUrl || typeof window === 'undefined') return null;
  const url = new URL('/connexion', authUrl);
  url.searchParams.set('return_to', window.location.href);
  return url.toString();
}

export function OrganizationGate({ apiUrl, authUrl, kind, children }: OrganizationGateProps) {
  const client = useMemo(() => createApiClient({ baseUrl: apiUrl }), [apiUrl]);
  const queryClient = useQueryClient();
  const [requested, setRequested] = useState(() => requestedOrganization(kind));
  const query = useQuery({ queryKey: ['api', 'organizations', kind], queryFn: () => listOrganizations(client, kind), retry: false, staleTime: Infinity });
  const organization = query.data ? chooseOrganization(query.data, requested) : null;
  const session = useMemo(() => (organization ? { client, organization } : null), [client, organization]);
  const current = organization?.organization;

  useEffect(() => {
    if (current === undefined) return;
    rememberOrganization(kind, current);
    forgetOrganizationParam();
  }, [kind, current]);

  const switchTo = useCallback(
    (next: string) => {
      if (next === current) return;
      rememberOrganization(kind, next);
      queryClient.clear();
      setRequested(next);
    },
    [kind, current, queryClient],
  );
  const switcher = useMemo(
    () => (query.data && current !== undefined ? { organizations: query.data, current, switchTo } : null),
    [query.data, current, switchTo],
  );

  if (query.isPending) {
    return (
      <div className="flex justify-center p-8">
        <Spinner size={32} label="Ouverture de votre espace" />
      </div>
    );
  }

  if (query.isError) {
    const unauthenticated = query.error instanceof ApiError && query.error.status === 401;
    const href = unauthenticated ? signInHref(authUrl) : null;
    return (
      <div className="p-4">
        <Alert tone="danger" title={unauthenticated ? 'Connexion requise' : 'Impossible d’ouvrir votre espace'}>
          <span className="flex flex-wrap items-center gap-2">
            {unauthenticated ? 'Connectez-vous pour accéder à votre espace.' : query.error.message}
            {href ? (
              <Button asChild variant="link" size="sm">
                <a href={href}>Se connecter</a>
              </Button>
            ) : (
              <Button variant="link" size="sm" onClick={() => void query.refetch()}>
                Réessayer
              </Button>
            )}
          </span>
        </Alert>
      </div>
    );
  }

  if (session === null) {
    return (
      <div className="p-4">
        <Alert tone="warning" title="Aucune organisation">
          {kind === 'agency'
            ? 'Votre compte n’est membre d’aucune agence. Demandez une invitation au titulaire du compte de votre agence.'
            : 'Votre compte n’a pas encore d’espace bailleur. Créez-le depuis votre profil.'}
        </Alert>
      </div>
    );
  }

  return (
    <SessionContext value={session}>
      <SwitcherContext value={switcher}>{children}</SwitcherContext>
    </SessionContext>
  );
}
