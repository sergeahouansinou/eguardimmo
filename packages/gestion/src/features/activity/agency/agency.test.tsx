import { fireEvent, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { saveBlob } from '../../finances/rent/download';
import * as api from '../api/fixtures';
import { activityUrl, problem, renderActivity } from '../testing';
import { AgencyJournalPage } from './AgencyJournalPage';

vi.mock('../../finances/rent/download', () => ({ saveBlob: vi.fn() }));

const SLOW = { timeout: 4000 };
const list = `GET ${activityUrl()}`;
const csv = `GET ${activityUrl('/export')}`;
const loaded = () => screen.findByRole('table', {}, SLOW);
const filters = () => within(screen.getByRole('region', { name: 'Journal' }));

beforeEach(() => {
  vi.setSystemTime(new Date('2026-11-13T12:00:00Z'));
});
afterEach(() => {
  vi.useRealTimers();
  vi.mocked(saveBlob).mockClear();
});

describe('journal de l’agence', () => {
  it('affiche les colonnes, les compteurs et le détail des sept derniers jours', async () => {
    const { calls, container } = renderActivity(<AgencyJournalPage />, { [list]: { body: api.agencyPage(api.agencyRows) } });
    const table = await loaded();

    const headers = within(table).getAllByRole('columnheader').map((cell) => cell.textContent);
    expect(headers).toEqual(['Date', 'Par', 'Action', 'Objet', 'Détail', 'Actions']);
    const rows = within(table).getAllByRole('row').slice(1).map((row) => norm(row.textContent));
    expect(rows[0]).toContain('13/11/2026 à 10:42');
    expect(rows[0]).toContain('Camille Martin');
    expect(rows[0]).toContain('Bail BL-2026-00012');
    expect(rows[0]).toContain('1 220,00 €, virement');
    expect(rows[1]).toContain('Comptable → Gestionnaire');
    expect(rows[1]).toContain('Membre de l’équipe');
    expect(rows[2]).toContain('Système');
    expect(within(table).getByRole('link', { name: 'Bail BL-2026-00012' }).getAttribute('href')).toBe(`/baux/${api.IDS.lease}`);
    expect(screen.getByRole('tab', { name: /Tout/ }).textContent).toBe('Tout3');
    expect(screen.getByRole('tab', { name: /Droits et sécurité/ }).textContent).toBe('Droits et sécurité2');
    expect(screen.getByText('3 résultats')).toBeTruthy();
    expect(screen.getByText('Affichage de 1 à 3 sur 3')).toBeTruthy();
    const call = calls.find((entry) => entry.path === activityUrl());
    expect(Object.fromEntries(call?.search ?? [])).toEqual({ from: '2026-11-07', to: '2026-11-14', per_page: '25', counts: '1' });
    await expectNoA11yViolations(container);
  });

  it('transmet la famille, la recherche, le tri et la page suivante au serveur', async () => {
    const { calls } = renderActivity(<AgencyJournalPage />, { [list]: { body: api.agencyPage(api.agencyRows, 'suite', 40) } });
    await loaded();
    const asked = (params: Record<string, string | null>) => calls.some((call) => Object.entries(params).every(([key, value]) => call.search.get(key) === value));

    await userEvent.click(screen.getByRole('button', { name: 'Page suivante' }));
    await waitFor(() => { expect(asked({ cursor: 'suite' })).toBe(true); }, SLOW);

    await userEvent.click(screen.getByRole('tab', { name: /Argent/ }));
    await waitFor(() => { expect(asked({ group: 'money', cursor: null })).toBe(true); }, SLOW);

    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher dans le journal' }), 'relance');
    await waitFor(() => { expect(asked({ q: 'relance', field: 'all' })).toBe(true); }, SLOW);

    await userEvent.click(await screen.findByRole('button', { name: 'Date' }, SLOW));
    await waitFor(() => { expect(asked({ sort: 'oldest', q: 'relance' })).toBe(true); }, SLOW);
  });

  it('filtre par période, collaborateur et objet', async () => {
    const { calls } = renderActivity(<AgencyJournalPage />, { [list]: { body: api.agencyPage(api.agencyRows) } });
    await loaded();

    await userEvent.click(filters().getByRole('button', { name: /^Période/ }));
    await userEvent.click(await screen.findByRole('checkbox', { name: '30 derniers jours' }));
    await waitFor(() => { expect(calls.some((call) => call.search.get('from') === '2026-10-15')).toBe(true); }, SLOW);
    await userEvent.keyboard('{Escape}');

    await userEvent.click(filters().getByRole('button', { name: /^Collaborateur/ }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Alex Dupont' }));
    await waitFor(() => { expect(calls.some((call) => call.search.get('actor') === '0198a0a0-0000-7000-8000-0000000000a2')).toBe(true); }, SLOW);
    await userEvent.keyboard('{Escape}');

    await userEvent.click(filters().getByRole('button', { name: /^Objet/ }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Bail' }));
    await waitFor(() => { expect(calls.some((call) => call.search.get('object_type') === 'lease')).toBe(true); }, SLOW);
  });

  it('ouvre le détail d’une entrée depuis le menu de la ligne', async () => {
    renderActivity(<AgencyJournalPage />, { [list]: { body: api.agencyPage(api.agencyRows) }, [`GET ${activityUrl(`/${api.IDS.entry}`)}`]: { body: { data: api.detail } } });
    await loaded();

    await userEvent.click(screen.getAllByRole('button', { name: /^Plus d’actions/ })[0] ?? document.body);
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Détail de l’entrée' }));

    const dialog = await screen.findByRole('dialog', { name: 'Détail de l’entrée' });
    expect(await within(dialog).findByText('REQ-4242', {}, SLOW)).toBeTruthy();
  });

  it('applique des dates précises et refuse une période inversée sans appeler le serveur', async () => {
    const { calls } = renderActivity(<AgencyJournalPage />, { [list]: { body: api.agencyPage(api.agencyRows) } });
    await loaded();
    await userEvent.click(filters().getByRole('button', { name: /^Plus de filtres/ }));

    fireEvent.change(await screen.findByLabelText('Du (inclus)'), { target: { value: '2026-03-01' } });
    fireEvent.change(screen.getByLabelText('Au (inclus)'), { target: { value: '2026-03-31' } });
    await waitFor(() => { expect(calls.some((call) => call.search.get('from') === '2026-03-01' && call.search.get('to') === '2026-04-01')).toBe(true); }, SLOW);

    fireEvent.change(screen.getByLabelText('Au (inclus)'), { target: { value: '2026-02-01' } });
    expect(await screen.findByText('La date de fin doit être postérieure ou égale à celle de début.')).toBeTruthy();
    expect(calls.some((call) => call.search.get('to') === '2026-02-02')).toBe(false);
  });

  it('exporte le journal avec les filtres affichés', async () => {
    const { calls } = renderActivity(<AgencyJournalPage />, { [list]: { body: api.agencyPage(api.agencyRows) }, [csv]: { csv: 'date\n' } });
    await loaded();

    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));
    await userEvent.click(within(await screen.findByRole('dialog', { name: 'Exporter le journal d’activité' })).getByRole('button', { name: 'Exporter' }));

    await waitFor(() => { expect(saveBlob).toHaveBeenCalledWith(expect.anything(), 'journal-activite-2026-11-13.csv'); }, SLOW);
    expect(calls.find((entry) => entry.path === activityUrl('/export'))?.search.get('from')).toBe('2026-11-07');
  });

  it('garde l’écran restreint du gestionnaire, sans lire le journal', async () => {
    const { calls } = renderActivity(<AgencyJournalPage />, {}, { role: 'manager' });

    expect(await screen.findByText('Ouvrez l’historique depuis une fiche', {}, SLOW)).toBeTruthy();
    expect(calls.some((entry) => entry.path === activityUrl())).toBe(false);
  });

  it('refuse le comptable', async () => {
    const { calls } = renderActivity(<AgencyJournalPage />, {}, { role: 'accountant' });

    expect(await screen.findByText('Journal indisponible pour votre rôle', {}, SLOW)).toBeTruthy();
    expect(calls.some((entry) => entry.path === activityUrl())).toBe(false);
  });

  it('signale une panne sans afficher de tableau', async () => {
    renderActivity(<AgencyJournalPage />, { [list]: problem(500, 'server_error', 'Erreur interne') });

    expect(await screen.findByText(/Impossible de charger le journal/, {}, SLOW)).toBeTruthy();
    expect(screen.queryByRole('table')).toBeNull();
  });
});
