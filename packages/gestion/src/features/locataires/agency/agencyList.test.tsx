import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { awaDetail, detailResponse, tenanciesResponse } from '../api/responses.fixtures';
import * as csv from '../kit/csv';
import { anaisRow, louisRow, tenantsPage } from './api/fixtures';
import { AgencyLocatairesPage } from './screens';
import { listRoutes, orgPath, renderAgency } from './testing';

const norm = (text: string | null | undefined): string => (text ?? '').replace(/\s/g, ' ');

afterEach(() => {
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

async function table() {
  return screen.findByRole('table');
}

describe('liste des locataires de l’agence', () => {
  it('affiche les indicateurs, les onglets et les lignes servis par l’API', async () => {
    renderAgency(<AgencyLocatairesPage />, listRoutes());

    const rows = within(await table()).getAllByRole('row');
    expect(norm(rows[1]?.textContent)).toContain('Louis Petit');
    expect(norm(rows[1]?.textContent)).toContain('depuis le 01/04/2026');
    expect(norm(rows[1]?.textContent)).toContain('Studio 4 · Vide');
    expect(norm(rows[1]?.textContent)).toContain('5 rue Vendôme, Lyon');
    expect(norm(rows[1]?.textContent)).toContain('Famille Bernard');
    expect(norm(rows[1]?.textContent)).toContain('450,00 €');
    expect(norm(rows[1]?.textContent)).toContain('03/10/2026');
    expect(norm(rows[1]?.textContent)).toContain('Impayé, 12 jours');
    expect(norm(rows[2]?.textContent)).toContain('À jour');

    const summary = screen.getByRole('region', { name: 'Synthèse des locataires' });
    expect(norm(summary.textContent)).toContain('2 baux en cours, 0 préavis');
    expect(norm(summary.textContent)).toContain('1 locataire, la plus ancienne : 12 jours');
    expect(norm(summary.textContent)).toContain('91 %');
    expect(screen.getByRole('tab', { name: /Sans bail\s*4/ })).toBeTruthy();
    expect(screen.getByRole('tab', { name: /À suivre\s*1/ })).toBeTruthy();
    expect(screen.getByRole('tab', { name: /Anciens locataires\s*3/ })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Relancer les débiteurs' }).getAttribute('href')).toBe('/finances/impayes');
    expect(screen.getByRole('link', { name: 'Ajouter un locataire' }).getAttribute('href')).toBe('/locataires/nouveau');
  });

  it('envoie l’onglet, le tri et la recherche à l’API', async () => {
    const user = userEvent.setup();
    const api = renderAgency(<AgencyLocatairesPage />, listRoutes());
    await table();
    const last = () => api.callsTo('/reporting/tenants').at(-1)?.search;

    await user.click(screen.getByRole('tab', { name: /Sans bail/ }));
    await waitFor(() => { expect(last()?.get('view')).toBe('without_lease'); });

    await user.click(within(await table()).getByRole('button', { name: 'Logement' }));
    await waitFor(() => { expect(last()?.get('sort')).toBe('unit'); });
    expect(last()?.get('direction')).toBe('asc');

    await user.type(screen.getByRole('searchbox', { name: 'Rechercher un locataire' }), 'roux');
    await waitFor(() => { expect(last()?.get('q')).toBe('roux'); });
  });

  it('filtre par dette avec des montants en unités mineures', async () => {
    const user = userEvent.setup();
    const api = renderAgency(<AgencyLocatairesPage />, listRoutes());
    await table();

    await user.click(screen.getByRole('button', { name: 'Dette', expanded: false }));
    const panel = screen.getByRole('dialog', { name: 'Dette' });
    await user.type(within(panel).getByRole('textbox', { name: 'De' }), '12,5');
    await user.click(within(panel).getByRole('button', { name: /Plus d’un loyer/ }));

    await waitFor(() => {
      const search = api.callsTo('/reporting/tenants').at(-1)?.search;
      expect(search?.get('amount_min')).toBe('1250');
      expect(search?.get('debt')).toBe('over_one_rent');
    });
  });

  it('propose les actions de ligne et réclame l’attestation manquante', async () => {
    const user = userEvent.setup();
    const api = renderAgency(<AgencyLocatairesPage />, listRoutes());
    await table();

    await user.click(screen.getByRole('button', { name: 'Plus d’actions, Anaïs Roux' }));
    for (const label of ['Modifier', 'Fiche locataire', 'Envoyer un message', 'Créer un bail', 'Prendre rendez-vous', 'Générer un courrier', 'Archiver']) {
      expect(screen.getByRole('menuitem', { name: label })).toBeTruthy();
    }
    await user.click(screen.getByRole('menuitem', { name: 'Réclamer l’attestation' }));
    await waitFor(() => {
      expect(api.calls.some((call) => call.method === 'POST' && call.path === orgPath(`/leases/${anaisRow.lease.id}/insurance/reminder`))).toBe(true);
    });
  });

  it('archive un locataire après confirmation', async () => {
    const user = userEvent.setup();
    const api = renderAgency(<AgencyLocatairesPage />, {
      ...listRoutes(),
      [`POST ${orgPath(`/parties/${anaisRow.id}/archive`)}`]: { body: detailResponse(awaDetail) },
      [`GET ${orgPath('/leases/tenancies')}`]: { body: tenanciesResponse([]) },
    });
    await table();

    await user.click(screen.getByRole('button', { name: 'Plus d’actions, Anaïs Roux' }));
    await user.click(screen.getByRole('menuitem', { name: 'Archiver' }));
    await user.click(within(screen.getByRole('dialog', { name: 'Archiver ce locataire ?' })).getByRole('button', { name: 'Archiver' }));

    expect(await screen.findByText('Locataire archivé')).toBeTruthy();
    expect(api.calls.some((call) => call.method === 'POST' && call.path === orgPath(`/parties/${anaisRow.id}/archive`))).toBe(true);
  });

  it('exporte en CSV tous les locataires du filtre, page par page', async () => {
    const user = userEvent.setup();
    const download = vi.spyOn(csv, 'downloadCsv').mockImplementation(() => undefined);
    const api = renderAgency(<AgencyLocatairesPage />, {
      [`GET ${orgPath('/reporting/tenants')}`]: (search) =>
        search.get('per_page') === '100'
          ? { body: tenantsPage(search.get('page') === '1' ? [louisRow] : [anaisRow], { page: Number(search.get('page')), per_page: 100, total: 2, last_page: 2 }) }
          : { body: tenantsPage() },
    });
    await table();

    await user.click(screen.getByRole('button', { name: 'Exporter' }));
    const dialog = screen.getByRole('dialog', { name: 'Exporter les locataires' });
    expect(within(dialog).getByRole('checkbox', { name: 'Téléphone et e-mail' })).toHaveProperty('checked', false);
    expect(within(dialog).getByRole('checkbox', { name: 'Locataire' })).toHaveProperty('checked', true);
    await user.click(within(dialog).getByRole('button', { name: 'Exporter 2 lignes' }));

    await waitFor(() => { expect(download).toHaveBeenCalledTimes(1); });
    const [name, content] = download.mock.calls[0] ?? [];
    expect(name).toBe('locataires.csv');
    expect(content).toContain('Louis Petit');
    expect(content).toContain('Anaïs Roux');
    expect(content).not.toContain('louis.petit@exemple.fr');
    expect(api.callsTo('/reporting/tenants').filter((call) => call.search.get('per_page') === '100')).toHaveLength(2);
  });

  it('affiche la barre de sélection et la bascule en cartes', async () => {
    const user = userEvent.setup();
    renderAgency(<AgencyLocatairesPage />, listRoutes());
    await table();

    await user.click(screen.getByRole('checkbox', { name: 'Sélectionner Louis Petit' }));
    const bar = screen.getByRole('region', { name: 'Actions groupées' });
    expect(norm(bar.textContent)).toContain('Dette : 450,00 €');

    await user.click(screen.getByRole('radio', { name: 'Cartes' }));
    expect(screen.getByRole('list', { name: 'Locataires en cartes' })).toBeTruthy();
  });

  it('signale une panne sans la confondre avec une liste vide', async () => {
    renderAgency(<AgencyLocatairesPage />, { [`GET ${orgPath('/reporting/tenants')}`]: { status: 500, body: { title: 'Panne', status: 500 } } });

    expect(await screen.findByText('Les locataires n’ont pas pu être chargés')).toBeTruthy();
    expect(screen.queryByText('Aucun locataire dans cette vue')).toBeNull();
  });
});
