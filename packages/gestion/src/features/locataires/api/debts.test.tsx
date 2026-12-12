import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import type { ComponentProps, ReactNode } from 'react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { ToastProvider, TooltipProvider } from '@eguardimmo/ui';
import { expectNoA11yViolations } from '../../../../test/axe';
import { FROZEN_NOW, norm } from '../../../../test/lots';
import { RecoverySourceProvider, createApiRecoverySource } from '../../finances/recovery';
import * as recovery from '../../finances/recovery/api/responses.fixtures';
import { TenantRequestsAccessProvider, tenantRequestsPermissions } from '../../tenantRequests';
import { GestionNavigationProvider } from '../kit';
import { GestionDataModeProvider } from '../kit/sourceContext';
import { LocatairesPage } from '../LocatairesPage';
import { LocatairesSourceProvider } from '../source';
import { createApiLocatairesSource } from './apiSource';
import * as api from './responses.fixtures';
import { listRoutes, mockApi, org } from './testing';
import type { MockRoute } from './testing';

function Link({ href, children, ...props }: ComponentProps<'a'> & { href: string }) {
  return <a href={href} {...props}>{children}</a>;
}

const [realDebtor] = recovery.debtors.data;
if (!realDebtor) throw new Error('Fixture des débiteurs incomplète');
const awaDebt = { ...recovery.debtors, data: [{ ...realDebtor, party: { id: api.IDS.awa, name: 'Awa Diallo' } }] };
const debtorsPath = org('/recovery/debtors');

function renderList(debtors: MockRoute, pending = false) {
  const mock = mockApi({ ...listRoutes(), [`GET ${debtorsPath}`]: debtors });
  const locataires = createApiLocatairesSource({ client: mock.client, organizationId: api.IDS.org }, { now: () => FROZEN_NOW });
  const apiRecovery = createApiRecoverySource({ client: mock.client, organizationId: api.IDS.org, role: 'manager' }, { now: () => FROZEN_NOW });
  const recoverySource = pending ? { ...apiRecovery, debtors: () => new Promise<never>(() => undefined) } : apiRecovery;
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const wrap = (children: ReactNode) => (
    <QueryClientProvider client={client}>
      <TooltipProvider>
        <ToastProvider>
          <GestionDataModeProvider mode="api">
            <GestionNavigationProvider value={{ Link, push: vi.fn(), search: new URLSearchParams() }}>
              <LocatairesSourceProvider source={locataires}>
                <RecoverySourceProvider source={recoverySource}>
                  <TenantRequestsAccessProvider source={tenantRequestsPermissions(null)}>{children}</TenantRequestsAccessProvider>
                </RecoverySourceProvider>
              </LocatairesSourceProvider>
            </GestionNavigationProvider>
          </GestionDataModeProvider>
        </ToastProvider>
      </TooltipProvider>
    </QueryClientProvider>
  );
  return { ...render(wrap(<LocatairesPage />)), ...mock };
}

const rowOf = (name: string): string => {
  const row = screen.getByRole('link', { name }).closest('li');
  if (!row) throw new Error(`Ligne absente : ${name}`);
  return norm(row.textContent);
};

const showAll = async () => {
  await screen.findByRole('link', { name: 'Marc Chevalier' });
  await userEvent.click(screen.getByRole('tab', { name: /Tous/ }));
};

const originalCreate = URL.createObjectURL.bind(URL);
const originalRevoke = URL.revokeObjectURL.bind(URL);
beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(FROZEN_NOW);
});
afterEach(() => {
  vi.useRealTimers();
  Object.assign(URL, { createObjectURL: originalCreate, revokeObjectURL: originalRevoke });
});

describe('dette échue dans la liste des locataires (mode API)', () => {
  it('affiche la dette lue au recouvrement et un tiret pour les locataires à jour', async () => {
    const { container, callsTo } = renderList({ body: awaDebt });
    await showAll();

    expect(await screen.findByText('2 200 €')).toBeTruthy();
    expect(rowOf('Awa Diallo')).toContain('2 200 €');
    expect(screen.getByText('2 200 €').className).toContain('text-fg-danger');
    expect(rowOf('Marc Chevalier')).toContain('—');
    expect(screen.getByRole('combobox', { name: /Solde/ })).toBeTruthy();
    expect(callsTo('GET', debtorsPath)).toHaveLength(1);
    await expectNoA11yViolations(container);
  });

  it('ne garde que les locataires endettés avec le filtre Solde dû', async () => {
    renderList({ body: awaDebt });
    await showAll();
    await screen.findByText('2 200 €');

    await userEvent.click(screen.getByRole('combobox', { name: /Solde/ }));
    await userEvent.click(await screen.findByRole('option', { name: 'Solde dû' }));

    expect(screen.getByRole('link', { name: 'Awa Diallo' })).toBeTruthy();
    expect(screen.queryByRole('link', { name: 'Marc Chevalier' })).toBeNull();
  });

  it('ajoute la dette échue à l’export CSV', async () => {
    const createObjectURL = vi.fn<(blob: Blob) => string>(() => 'blob:csv');
    Object.assign(URL, { createObjectURL, revokeObjectURL: vi.fn() });
    renderList({ body: awaDebt });
    await showAll();
    await screen.findByText('2 200 €');

    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));

    const blob = createObjectURL.mock.calls[0]?.[0];
    if (!blob) throw new Error('Aucun fichier exporté');
    const lines = (await blob.text()).split(/\r?\n/).filter(Boolean).map(norm);
    expect(lines[0]).toContain('Bien;Dette échue');
    expect(lines.find((line) => line.startsWith('Awa Diallo'))).toMatch(/;2 200 €$/);
    expect(lines.find((line) => line.startsWith('Marc Chevalier'))).toMatch(/;$/);
  });

  it('signale un refus du serveur au lieu de masquer la dette en silence', async () => {
    renderList({ status: 403, body: { title: 'Double authentification requise', status: 403, code: 'two_factor_required', detail: 'Activez la double authentification.' } });
    await showAll();

    expect(await screen.findByText('Les dettes des locataires n’ont pas pu être chargées.')).toBeTruthy();
    expect(screen.queryByRole('combobox', { name: /Solde/ })).toBeNull();
  });

  it('attend la dette avant d’autoriser l’export', async () => {
    renderList({ body: awaDebt }, true);
    await screen.findByRole('link', { name: 'Marc Chevalier' });

    expect(screen.getByRole<HTMLButtonElement>('button', { name: 'Exporter' }).disabled).toBe(true);
  });

  it('signale une panne de lecture des dettes sans bloquer la liste', async () => {
    renderList({ status: 500, body: { title: 'Server Error', status: 500, detail: 'panne' } });
    await showAll();

    expect(await screen.findByText('Les dettes des locataires n’ont pas pu être chargées.')).toBeTruthy();
    expect(within(screen.getByRole('region', { name: 'Liste des locataires' })).getByRole('link', { name: 'Awa Diallo' })).toBeTruthy();
    expect(screen.queryByRole('combobox', { name: /Solde/ })).toBeNull();
  });
});
