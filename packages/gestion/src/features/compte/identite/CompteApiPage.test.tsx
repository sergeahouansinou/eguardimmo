import { OrganizationGate } from '@eguardimmo/shell';
import { ACCOUNT_IDS, devicesAfterRevocation, devicesResponse, meResponse, securityResponse } from '@eguardimmo/shell/account/fixtures';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import type { ReactNode } from 'react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { EquipeApiProvider } from '../../../api/EquipeApiProvider';
import { CompteApiPage, SecuriteApiPage } from './CompteApiPage';

const profiles = (kind: 'agency' | 'individual') => ({
  data: [{ space: 'organization', label: 'Agence Les Tilleuls', meta: { organization: ACCOUNT_IDS.organization, kind, role: 'owner' } }],
});
const MEMBERS_PATH = `GET /api/v1/org/${ACCOUNT_IDS.organization}/members`;

const member = (id: string, firstName: string, lastName: string, overrides: Record<string, unknown> = {}) => ({
  id,
  first_name: firstName,
  last_name: lastName,
  email: `${firstName.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase()}.${lastName.toLowerCase()}@example.com`,
  role: 'manager',
  status: 'active',
  scope: { type: 'all', property_ids: [] },
  two_factor: 'enabled',
  last_login_at: '2026-11-15T08:30:00+00:00',
  invited_at: null,
  joined_at: '2026-11-01T09:00:00+00:00',
  message: null,
  self: false,
  ...overrides,
});

const membersResponse = (twoFactorRequired: boolean, members: readonly object[]) => ({ data: members, meta: { two_factor_required: twoFactorRequired, seat_limit: 5 } });

const TEAM = [
  member('01934f6e-0000-7000-8000-0000000000b0', 'Sophie', 'Delmas', { role: 'owner', self: true }),
  member('01934f6e-0000-7000-8000-0000000000b1', 'Julien', 'Marchand'),
  member('01934f6e-0000-7000-8000-0000000000b2', 'Léa', 'Fontaine', { two_factor: 'disabled' }),
  member('01934f6e-0000-7000-8000-0000000000b3', 'Mathieu', 'Garnier', { status: 'invited', two_factor: 'pending', last_login_at: null, invited_at: '2026-11-15T09:00:00+00:00', joined_at: null }),
];

interface Reply {
  status?: number;
  body?: unknown;
}

function stubFetch(routes: Record<string, () => Reply>, kind: 'agency' | 'individual' = 'agency') {
  const calls: string[] = [];
  vi.stubGlobal(
    'fetch',
    vi.fn((input: RequestInfo | URL, init?: RequestInit) => {
      const url = new URL(typeof input === 'string' ? input : input instanceof URL ? input.href : input.url);
      const key = `${init?.method ?? 'GET'} ${url.pathname}`;
      calls.push(key);
      if (url.pathname === '/sanctum/csrf-cookie') return Promise.resolve(new Response(null, { status: 204 }));
      const handler: (() => Reply) | undefined = key === 'GET /api/v1/me/profiles' ? () => ({ body: profiles(kind) }) : routes[key];
      if (handler === undefined) return Promise.reject(new Error(`Appel réseau inattendu : ${key}`));
      const { status = 200, body } = handler();
      return Promise.resolve(new Response(status === 204 ? null : JSON.stringify(body ?? {}), { status, headers: { 'Content-Type': 'application/json' } }));
    }),
  );
  return calls;
}

function renderInGate(page: ReactNode, kind: 'agency' | 'individual' = 'agency') {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  return {
    user: userEvent.setup(),
    ...render(
      <QueryClientProvider client={client}>
        <OrganizationGate apiUrl="http://api.test" authUrl="http://localhost:3040" kind={kind}>
          <EquipeApiProvider>{page}</EquipeApiProvider>
        </OrganizationGate>
      </QueryClientProvider>,
    ),
  };
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe('Mon compte des espaces agence et bailleur en mode API', () => {
  it('lit l’identité sur /me avec le client de la session de l’organisation', async () => {
    const calls = stubFetch({ 'GET /api/v1/me': () => ({ body: meResponse }) });

    const { container } = renderInGate(<CompteApiPage />);

    expect(await screen.findByRole('heading', { level: 1, name: 'Mon compte' })).toBeTruthy();
    expect(await screen.findByText('Jeanne Martin')).toBeTruthy();
    expect(screen.getByText('jeanne@exemple.fr')).toBeTruthy();
    expect(await screen.findAllByText('Agence Les Tilleuls')).not.toHaveLength(0);
    expect(calls.every((call) => call.startsWith('GET '))).toBe(true);
    await expectNoA11yViolations(container);
  });

  it('refuse d’afficher le compte hors de la session de l’organisation', () => {
    const error = vi.spyOn(console, 'error').mockImplementation(() => undefined);
    const client = new QueryClient();

    expect(() => render(<QueryClientProvider client={client}><CompteApiPage /></QueryClientProvider>)).toThrow('OrganizationGate manquant');
    error.mockRestore();
  });
});

describe('Connexion et sécurité des espaces agence et bailleur en mode API', () => {
  it('affiche l’état de sécurité, les appareils et révoque l’appareil confirmé', async () => {
    let revoked = false;
    const calls = stubFetch({
      [MEMBERS_PATH]: () => ({ body: membersResponse(true, TEAM) }),
      'GET /api/v1/me/security': () => ({ body: securityResponse }),
      'GET /api/v1/me/devices': () => ({ body: revoked ? devicesAfterRevocation : devicesResponse }),
      [`DELETE /api/v1/me/devices/${ACCOUNT_IDS.otherDevice}`]: () => {
        revoked = true;
        return { status: 204 };
      },
    });

    const { container, user } = renderInGate(<SecuriteApiPage />);

    expect(await screen.findByRole('heading', { level: 1, name: 'Connexion et sécurité' })).toBeTruthy();
    expect(await screen.findByText('Non activée')).toBeTruthy();
    expect(await screen.findByText('Pixel 9')).toBeTruthy();
    await expectNoA11yViolations(container);
    await user.click(screen.getByRole('button', { name: 'Révoquer Pixel 9' }));
    const dialog = await screen.findByRole('dialog', { name: 'Révoquer Pixel 9 ?' });
    await user.click(within(dialog).getByRole('button', { name: 'Révoquer l’appareil' }));

    expect(await screen.findByText('« Pixel 9 » a été déconnecté.')).toBeTruthy();
    await waitFor(() => { expect(screen.queryByRole('button', { name: /Révoquer/ })).toBeNull(); });
    expect(calls.filter((call) => call.startsWith('DELETE'))).toEqual([`DELETE /api/v1/me/devices/${ACCOUNT_IDS.otherDevice}`]);
    expect(screen.getByRole('link', { name: /Supprimer mon compte/ }).getAttribute('href')).toBe('http://localhost:3040/compte/supprimer');
  });

  it('reprend les règles de l’agence : double authentification exigée et membres qui ne l’ont pas activée', async () => {
    stubFetch({ [MEMBERS_PATH]: () => ({ body: membersResponse(true, TEAM) }), 'GET /api/v1/me/security': () => ({ body: securityResponse }), 'GET /api/v1/me/devices': () => ({ body: devicesResponse }) });

    const { container } = renderInGate(<SecuriteApiPage />);

    const rules = await screen.findByRole('region', { name: 'Règles de l\'agence' });
    expect(await within(rules).findByText('Double authentification obligatoire')).toBeTruthy();
    expect(within(rules).getByText('Exigée')).toBeTruthy();
    expect(within(rules).getByText('2 sur 3 membres actifs l\'ont activée')).toBeTruthy();
    expect(within(rules).getByText('1 membre sans double authentification')).toBeTruthy();
    expect(within(rules).getByText(/Léa Fontaine/)).toBeTruthy();
    expect(within(rules).queryByText(/Mathieu Garnier/)).toBeNull();
    expect(within(rules).getByRole('link', { name: 'Voir l\'équipe' }).getAttribute('href')).toBe('/equipe');
    await expectNoA11yViolations(container);
  });

  it('n’affiche pas d’alerte quand tous les membres actifs ont activé la double authentification, et indique une exigence facultative', async () => {
    stubFetch({ [MEMBERS_PATH]: () => ({ body: membersResponse(false, TEAM.filter((entry) => entry.two_factor === 'enabled')) }), 'GET /api/v1/me/security': () => ({ body: securityResponse }), 'GET /api/v1/me/devices': () => ({ body: devicesResponse }) });

    renderInGate(<SecuriteApiPage />);

    const rules = await screen.findByRole('region', { name: 'Règles de l\'agence' });
    expect(await within(rules).findByText('Facultative')).toBeTruthy();
    expect(within(rules).getByText('2 sur 2 membres actifs l\'ont activée')).toBeTruthy();
    expect(within(rules).queryByText(/sans double authentification/)).toBeNull();
  });

  it('signale l’échec de lecture de l’équipe sans masquer le reste de la sécurité', async () => {
    stubFetch({ [MEMBERS_PATH]: () => ({ status: 500, body: {} }), 'GET /api/v1/me/security': () => ({ body: securityResponse }), 'GET /api/v1/me/devices': () => ({ body: devicesResponse }) });

    renderInGate(<SecuriteApiPage />);

    expect(await screen.findByText('Les règles de l\'agence n\'ont pas pu être chargées')).toBeTruthy();
    expect(await screen.findByText('Non activée')).toBeTruthy();
  });

  it('ne montre pas les règles d’agence dans un espace bailleur', async () => {
    const calls = stubFetch({ 'GET /api/v1/me/security': () => ({ body: securityResponse }), 'GET /api/v1/me/devices': () => ({ body: devicesResponse }) }, 'individual');

    renderInGate(<SecuriteApiPage />, 'individual');

    expect(await screen.findByText('Non activée')).toBeTruthy();
    expect(screen.queryByRole('region', { name: 'Règles de l\'agence' })).toBeNull();
    expect(calls.some((call) => call.includes('/members'))).toBe(false);
  });
});
