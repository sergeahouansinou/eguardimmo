import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { OrganizationGate, useOrganizationSession, useOrganizationSwitcher } from './OrganizationGate';

const ORG = '01934f6e-0000-7000-8000-00000000000a';

function reply(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });
}

function stubFetch(response: () => Response) {
  const fetchMock = vi.fn(() => Promise.resolve(response()));
  vi.stubGlobal('fetch', fetchMock);
  return fetchMock;
}

function Probe() {
  const session = useOrganizationSession();
  return <p>{`${session?.organization.name ?? 'aucune'} · ${session?.organization.role ?? ''}`}</p>;
}

function renderGate() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={client}>
      <OrganizationGate apiUrl="https://api.test" authUrl="https://auth.test" kind="individual">
        <Probe />
      </OrganizationGate>
    </QueryClientProvider>,
  );
}

afterEach(() => {
  vi.unstubAllGlobals();
  window.localStorage.clear();
  window.history.replaceState(null, '', '/');
});

const PORT = '01934f6e-0000-7000-8000-0000000000a1';
const HALLES = '01934f6e-0000-7000-8000-0000000000a2';

const deuxAgences = {
  data: [
    { space: 'organization', label: 'Agence du Port', meta: { organization: PORT, kind: 'agency', role: 'owner' } },
    { space: 'organization', label: 'Agence des Halles', meta: { organization: HALLES, kind: 'agency', role: 'manager' } },
  ],
};

function SwitchProbe() {
  const session = useOrganizationSession();
  const switcher = useOrganizationSwitcher();
  return (
    <>
      <p>{`ouverte : ${session?.organization.name ?? 'aucune'}`}</p>
      {switcher?.organizations.map((organization) => (
        <button key={organization.organization} type="button" onClick={() => { switcher.switchTo(organization.organization); }}>
          {organization.name}
        </button>
      ))}
    </>
  );
}

function renderAgencyGate() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  render(
    <QueryClientProvider client={client}>
      <OrganizationGate apiUrl="https://api.test" authUrl="https://auth.test" kind="agency">
        <SwitchProbe />
      </OrganizationGate>
    </QueryClientProvider>,
  );
  return client;
}

describe('OrganizationGate avec plusieurs agences', () => {
  it('ouvre la première agence par défaut et la mémorise', async () => {
    stubFetch(() => reply(200, deuxAgences));
    renderAgencyGate();
    await screen.findByText('ouverte : Agence du Port');
    expect(window.localStorage.getItem('eg-organisation-agency')).toBe(PORT);
  });

  it('ouvre l’agence demandée dans l’adresse, la mémorise et retire le paramètre', async () => {
    stubFetch(() => reply(200, deuxAgences));
    window.history.replaceState(null, '', `/baux?organisation=${HALLES}&tri=date`);
    renderAgencyGate();
    await screen.findByText('ouverte : Agence des Halles');
    expect(window.localStorage.getItem('eg-organisation-agency')).toBe(HALLES);
    expect(window.location.pathname + window.location.search).toBe('/baux?tri=date');
  });

  it('rouvre l’agence mémorisée', async () => {
    stubFetch(() => reply(200, deuxAgences));
    window.localStorage.setItem('eg-organisation-agency', HALLES);
    renderAgencyGate();
    await screen.findByText('ouverte : Agence des Halles');
  });

  it('revient à la première agence quand l’agence mémorisée n’est plus accessible', async () => {
    stubFetch(() => reply(200, deuxAgences));
    window.localStorage.setItem('eg-organisation-agency', '01934f6e-0000-7000-8000-0000000000ff');
    renderAgencyGate();
    await screen.findByText('ouverte : Agence du Port');
    expect(window.localStorage.getItem('eg-organisation-agency')).toBe(PORT);
  });

  it('change d’agence sur place et vide le cache de l’agence précédente', async () => {
    stubFetch(() => reply(200, deuxAgences));
    const client = renderAgencyGate();
    await screen.findByText('ouverte : Agence du Port');
    client.setQueryData(['org', 'donnée'], 'de l’Agence du Port');

    await userEvent.click(screen.getByRole('button', { name: 'Agence des Halles' }));

    await screen.findByText('ouverte : Agence des Halles');
    expect(client.getQueryData(['org', 'donnée'])).toBeUndefined();
    expect(window.localStorage.getItem('eg-organisation-agency')).toBe(HALLES);
  });
});

describe('OrganizationGate', () => {
  it('ouvre l’espace de l’organisation du bon type et fournit la source Équipe', async () => {
    const fetchMock = stubFetch(() =>
      reply(200, {
        data: [
          { space: 'organization', label: 'Agence Delmas', meta: { organization: '01934f6e-0000-7000-8000-00000000000b', kind: 'agency', role: 'admin' } },
          { space: 'organization', label: 'Awa Diallo', meta: { organization: ORG, kind: 'individual', role: 'owner' } },
        ],
      }),
    );

    renderGate();

    await screen.findByText('Awa Diallo · owner');
    expect(fetchMock).toHaveBeenCalledWith('https://api.test/api/v1/me/profiles', expect.objectContaining({ credentials: 'include' }));
  });

  it('propose la connexion avec retour quand la session est absente', async () => {
    stubFetch(() => reply(401, { type: 'about:blank', title: 'Unauthenticated', status: 401, code: 'unauthenticated' }));

    renderGate();

    await screen.findByText('Connexion requise');
    const link = screen.getByRole('link', { name: 'Se connecter' });
    expect(link.getAttribute('href')).toMatch(/^https:\/\/auth\.test\/connexion\?return_to=/);
  });

  it('signale l’absence d’espace bailleur', async () => {
    stubFetch(() => reply(200, { data: [{ space: 'tenant', label: 'Locataire', meta: {} }] }));

    renderGate();

    await screen.findByText('Aucune organisation');
    expect(screen.queryByText(/Awa Diallo/)).toBeNull();
  });

  it('propose de réessayer quand le serveur est en erreur', async () => {
    stubFetch(() => reply(500, { type: 'about:blank', title: 'Erreur', status: 500, code: 'server_error' }));

    renderGate();

    await screen.findByText('Impossible d’ouvrir votre espace');
    screen.getByRole('button', { name: 'Réessayer' });
  });
});
