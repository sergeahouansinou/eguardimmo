import { cleanup, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { problem } from '../../../orgapi/testing';
import { IDS, debtRow, paidRow, portfolioPage, vacantRow } from '../api/fixtures';
import { downloadFile } from '../../lib/files';
import { AgencyPortfolioScreen } from '../PortfolioScreen';
import { listRoutes, portfolioUrl, renderAgency, url } from '../testing';

vi.mock('../../lib/files', async (original) => ({ ...(await original<typeof import('../../lib/files')>()), downloadFile: vi.fn() }));

afterEach(cleanup);

const text = (element: Element) => element.textContent.replace(/\u00a0|\u202f/g, ' ');
function rowAt(index: number): HTMLElement {
  const row = within(screen.getByRole('table')).getAllByRole('row')[index + 1];
  if (!row) throw new Error(`Ligne ${String(index)} absente du tableau`);
  return row;
}
const lastSearch = (calls: { path: string; search: URLSearchParams }[]) => calls.filter((call) => call.path === portfolioUrl).at(-1)?.search;

async function open(body?: unknown) {
  const view = renderAgency(<AgencyPortfolioScreen />, listRoutes(body));
  await screen.findByRole('table');
  return view;
}

describe('AgencyPortfolioScreen', () => {
  it('affiche l’en-tête, les actions et les quatre indicateurs servis par l’API', async () => {
    const view = await open();
    expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Biens sous mandat14');
    expect(screen.getByText('14 lots rattachés à 6 mandants. Cliquez sur une photo pour ouvrir la fiche du bien.')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Ajouter un bien' }).getAttribute('href')).toBe('/biens/nouveau');
    expect(screen.getByRole('button', { name: /Exporter/ })).toBeTruthy();
    const content = text(view.container);
    for (const expected of ['Lots sous mandat', '14 loués · aucun vacant', 'Loyers appelés', '13 200 €', 'Encaissé en novembre', '11 940 €', '90 % des loyers appelés', 'Dettes locataires', '1 260 €', '3 lots concernés']) {
      expect(content).toContain(expected);
    }
  });

  it('affiche les colonnes et les lignes dans l’ordre de la planche', async () => {
    await open();
    const headers = within(screen.getByRole('table')).getAllByRole('columnheader').map((cell) => cell.textContent.trim());
    expect(headers.slice(1)).toEqual(['Bien', 'Adresse', 'Location', 'Mandant', 'Locataire', 'Loyer CC', 'Dette', 'État', 'Actions']);
    const [debt, paid] = [rowAt(0), rowAt(1)];
    for (const expected of ['Apt 14', 'T2, 38 m²', '14 rue de la République', '69002 Lyon', 'Meublé', 'Marc Chevalier', 'Nadia Benali', '450,00 €', 'Impayé, 12 jours']) {
      expect(text(debt)).toContain(expected);
    }
    for (const expected of ['Apt 12', 'Vide', 'Thomas Girard', '700,00 €', '—', 'À jour']) expect(text(paid)).toContain(expected);
    expect(within(debt).getByRole('link', { name: 'Ouvrir la fiche de Apt 14' }).querySelector('img')?.getAttribute('src')).toContain(`/units/${IDS.unitDebt}/photos/${IDS.cover}/file`);
    expect(screen.getByText('Affichage de 1 à 2 sur 2')).toBeTruthy();
  });

  it('envoie les onglets, la recherche, le tri et les filtres à l’API', async () => {
    const user = userEvent.setup();
    const view = await open();
    for (const label of ['Tous', 'En dette', 'Préavis', 'Vacants', 'Mandat à renouveler']) expect(screen.getByRole('tab', { name: new RegExp(`^${label}`) })).toBeTruthy();
    expect(screen.getByRole('tab', { name: /^En dette/ }).textContent).toContain('3');

    await user.click(screen.getByRole('tab', { name: /^En dette/ }));
    await waitFor(() => { expect(lastSearch(view.calls)?.get('view')).toBe('debt'); });

    await user.click(within(await screen.findByRole('table')).getByRole('button', { name: /Loyer CC/ }));
    await waitFor(() => { expect(lastSearch(view.calls)?.get('sort')).toBe('rent'); });
    expect(lastSearch(view.calls)?.get('direction')).toBe('desc');

    await user.click(screen.getByRole('button', { name: /^Type de location/ }));
    await user.click(await screen.findByLabelText('Meublé', { selector: 'input' }));
    await waitFor(() => { expect(lastSearch(view.calls)?.get('letting')).toBe('furnished'); });

    await user.type(screen.getByRole('searchbox'), 'girard');
    await waitFor(() => { expect(lastSearch(view.calls)?.get('q')).toBe('girard'); });
  });

  it('ouvre la dette depuis l’indicateur et propose chaque filtre servi', async () => {
    const user = userEvent.setup();
    const view = await open();
    for (const label of ['Type de location', 'Type de bien', 'Ville', 'Mandant', 'Locataire', 'Dette', 'Plus de filtres']) {
      expect(screen.getAllByRole('button', { name: new RegExp(`^${label}`) }).length).toBeGreaterThan(0);
    }
    await user.click(screen.getByRole('button', { name: /Voir les lots en dette/ }));
    await waitFor(() => { expect(lastSearch(view.calls)?.get('view')).toBe('debt'); });
  });

  it('bascule en galerie avec photo, état, adresse, locataire et pied de carte', async () => {
    const user = userEvent.setup();
    await open();
    await user.click(screen.getByRole('button', { name: 'Galerie de photos' }));
    expect(screen.queryByRole('table')).toBeNull();
    const debt = screen.getByRole('article', { name: 'Apt 14' });
    for (const expected of ['Apt 14 · T2, 38 m²', '14 rue de la République, 69002 Lyon', 'Nadia Benali · Meublé', '450,00 € / mois', 'Dette 450,00 €', 'Impayé, 12 jours', 'Photos : 6']) {
      expect(text(debt)).toContain(expected);
    }
    expect(text(screen.getByRole('article', { name: 'Apt 12' }))).toContain('À jour');
    expect(within(debt).getByRole('checkbox', { name: 'Sélectionner Apt 14' })).toBeTruthy();
  });

  it('propose les actions de ligne et la sélection groupée', async () => {
    const user = userEvent.setup();
    const view = await open();
    await user.click(screen.getByRole('button', { name: 'Autres actions, Apt 12' }));
    await user.click(await screen.findByRole('menuitem', { name: 'Enregistrer un paiement' }));
    expect(view.push).toHaveBeenCalledWith(`/finances/encaissements/nouveau?bail=${IDS.leasePaid}`);

    await user.click(screen.getByRole('checkbox', { name: 'Sélectionner Apt 14' }));
    await user.click(screen.getByRole('checkbox', { name: 'Sélectionner Apt 12' }));
    expect(text(view.container)).toContain('Loyers : 1 150,00 €');
    await user.click(screen.getByRole('button', { name: 'Exporter la sélection' }));
    const [name, content] = vi.mocked(downloadFile).mock.calls.at(-1) ?? [];
    expect(name).toBe('biens-selection.csv');
    expect(content).toContain('Apt 14');
    expect(content).toContain(';450;450;EUR;');
  });

  it('garde un bien vacant sans loyer ni locataire', async () => {
    await open(portfolioPage([vacantRow]));
    expect(text(rowAt(0))).toContain('Studio 2');
    expect(text(rowAt(0))).toContain('Vacant');
  });

  it('distingue parc vide, filtres sans résultat et panne', async () => {
    const empty = portfolioPage([]);
    renderAgency(<AgencyPortfolioScreen />, listRoutes({ ...empty, kpis: { ...empty.kpis, units: { total: 0, rented: 0, vacant: 0, under_mandate: 0, mandants: 0 } } }));
    expect(await screen.findByText('Aucun bien pour le moment')).toBeTruthy();
    cleanup();

    renderAgency(<AgencyPortfolioScreen />, listRoutes(empty));
    expect(await screen.findByText('Aucun bien ne correspond')).toBeTruthy();
    cleanup();

    renderAgency(<AgencyPortfolioScreen />, { [`GET ${portfolioUrl}`]: problem(500, 'server_error'), [`GET ${url('/saved-views')}`]: { body: { data: [] } } });
    expect(await screen.findByText('Les biens n’ont pas pu être chargés')).toBeTruthy();
  });

  it('archive un bien après confirmation', async () => {
    const user = userEvent.setup();
    const view = await open(portfolioPage([debtRow, paidRow]));
    await user.click(screen.getByRole('button', { name: 'Autres actions, Apt 12' }));
    await user.click(await screen.findByRole('menuitem', { name: 'Archiver' }));
    expect(await screen.findByRole('dialog')).toBeTruthy();
    expect(view.calls.some((call) => call.method === 'POST')).toBe(false);
  });
});
