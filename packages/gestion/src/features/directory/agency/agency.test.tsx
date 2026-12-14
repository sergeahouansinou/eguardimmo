import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { FIXTURE_CATEGORY, FIXTURE_PARTY, FIXTURE_PROPERTY, cursorPageFixture } from '../api/fixtures';
import { dirUrl, problem, renderDirectory } from '../testing';
import { AgencyContactsPage } from './AgencyContactsPage';

const SLOW = { timeout: 4000 };
const url = dirUrl('/reporting/contacts');
const artisan = {
  id: FIXTURE_PARTY,
  display_name: 'Plomberie Sanvi',
  kind: 'company',
  profession: 'Plombier',
  is_archived: false,
  categories: [{ id: FIXTURE_CATEGORY, key: 'craftsman', label: 'Artisan', semantic_key: 'craftsman' }],
  is_guarantor: false,
  phone: '+22997000000',
  email: 'contact@plomberie-sanvi.fr',
  properties: { count: 5, label: null },
};
const guarantor = { ...artisan, id: FIXTURE_PROPERTY, display_name: 'Michel Roux', kind: 'person', profession: null, categories: [], is_guarantor: true, email: null, properties: { count: 1, label: 'Studio 4' } };
const body = (data: unknown[] = [artisan, guarantor], meta: Record<string, unknown> = {}) => ({
  data,
  meta: { page: 1, per_page: 25, total: data.length, last_page: 1, as_of: '2026-12-14', ...meta },
  counts: { all: 6, craftsman: 2, syndic: 1, guarantor: 1, other: 2 },
  facets: { categories: [{ id: FIXTURE_CATEGORY, label: 'Artisan' }], properties: [{ id: FIXTURE_PROPERTY, label: '22 cours Gambetta' }], professions: ['Plombier'] },
});
const table = () => screen.findByRole('table', { name: 'Contacts' }, SLOW);
const render = (answer: unknown = body(), role: 'owner' | 'accountant' = 'owner') => renderDirectory(<AgencyContactsPage />, { [`GET ${url}`]: { body: answer } }, { role });

describe('contacts de l’agence', () => {
  it('reprend la planche : compteurs, colonnes, catégorie et biens suivis', async () => {
    const { container, calls } = render();
    const grid = await table();

    expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Contacts6');
    expect(screen.getAllByRole('tab').map((tab) => tab.textContent)).toEqual(['Tous6', 'Artisans2', 'Syndics1', 'Garants1', 'Autres2']);
    expect(within(grid).getAllByRole('columnheader').map((header) => header.textContent)).toEqual(['Contact', 'Catégorie', 'Téléphone', 'E-mail', 'Biens suivis', 'Actions']);
    expect(within(grid).getByRole('link', { name: 'Plomberie Sanvi' }).getAttribute('href')).toBe(`/contacts/${FIXTURE_PARTY}`);
    expect(grid.textContent).toContain('5 biens');
    expect(grid.textContent).toContain('Studio 4');
    expect(grid.textContent).toContain('Garant');
    expect(Object.fromEntries(calls.find((call) => call.path === url)?.search ?? [])).toEqual({ view: 'all', status: 'active', scope: 'directory', sort: 'name', direction: 'asc', page: '1', per_page: '25' });
    await expectNoA11yViolations(container);
  });

  it('filtre, cherche, trie et change d’onglet côté serveur', async () => {
    const { calls } = render();
    const grid = await table();
    const sent = (key: string, value: string) => waitFor(() => { expect(calls.some((call) => call.path === url && call.search.get(key) === value)).toBe(true); }, SLOW);

    await userEvent.click(within(grid).getByRole('button', { name: 'Contact' }));
    await sent('direction', 'desc');
    await userEvent.click(screen.getByRole('button', { name: 'Métier' }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Plombier' }));
    await sent('profession', 'Plombier');
    await userEvent.keyboard('{Escape}');
    await userEvent.click(screen.getByRole('button', { name: 'Bien ou adresse' }));
    await userEvent.click(await screen.findByRole('checkbox', { name: '22 cours Gambetta' }));
    await sent('property', FIXTURE_PROPERTY);
    await userEvent.keyboard('{Escape}');
    await userEvent.click(screen.getByRole('button', { name: 'Plus de filtres' }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Archivés' }));
    await sent('status', 'archived');
    await userEvent.keyboard('{Escape}');
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher un contact' }), 'sanvi');
    await sent('q', 'sanvi');
    await userEvent.click(screen.getByRole('tab', { name: /^Artisans/ }));
    await sent('view', 'craftsman');
  });

  it('exporte toutes les pages en CSV', async () => {
    const create = vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:contacts');
    vi.spyOn(URL, 'revokeObjectURL').mockImplementation(() => undefined);
    const { calls } = renderDirectory(<AgencyContactsPage />, {
      [`GET ${url}`]: ({ search }) => ({ body: body(search.get('page') === '2' ? [guarantor] : [artisan], { total: 2, last_page: 2, page: Number(search.get('page')) }) }),
    });
    await table();

    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));

    await waitFor(() => { expect(create).toHaveBeenCalledTimes(1); });
    expect(calls.filter((call) => call.path === url && call.search.get('per_page') === '100').map((call) => call.search.get('page'))).toEqual(['1', '2']);
    create.mockRestore();
  });

  it('affiche l’échec du chargement puis recharge', async () => {
    let attempts = 0;
    renderDirectory(<AgencyContactsPage />, { [`GET ${url}`]: () => { attempts += 1; return attempts === 1 ? problem(500, 'server_error') : { body: body() }; } });
    expect(await screen.findByText('Impossible de charger les contacts', {}, SLOW)).toBeTruthy();
    expect(screen.queryByRole('table', { name: 'Contacts' })).toBeNull();
    await userEvent.click(screen.getByRole('button', { name: 'Réessayer' }));
    expect(await table()).toBeTruthy();
  });

  it('ne propose ni création ni import sans droit d’écriture', async () => {
    renderDirectory(<AgencyContactsPage />, { [`GET ${url}`]: { body: body() }, [`GET ${dirUrl('/parties')}`]: { body: cursorPageFixture([]) } }, { role: 'accountant' });
    await table();
    await userEvent.click(screen.getByRole('button', { name: 'Plus d’actions, Plomberie Sanvi' }));
    expect(await screen.findByRole('menuitem', { name: 'Ouvrir la fiche' })).toBeTruthy();
    expect(screen.queryByRole('menuitem', { name: 'Modifier' })).toBeNull();
    expect(screen.queryByRole('link', { name: 'Nouveau contact' })).toBeNull();
    expect(screen.queryByRole('button', { name: 'Importer un CSV' })).toBeNull();
  });
});
