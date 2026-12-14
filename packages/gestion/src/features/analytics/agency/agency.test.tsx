import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { saveBlob } from '../../finances/rent/download';
import * as api from '../api/fixtures';
import { problem, renderAnalytics, reportingUrl } from '../testing';
import { AgencyAnalyticsPage } from './AgencyAnalyticsPage';

vi.mock('../../finances/rent/download', () => ({ saveBlob: vi.fn(), safeFilename: (name: string) => name }));

const SLOW = { timeout: 4000 };
const read = `GET ${reportingUrl('/agency-analytics')}`;
const csv = `GET ${reportingUrl('/agency-analytics/export')}`;
const render = (routes = {}, role: 'owner' | 'manager' = 'owner') => renderAnalytics(<AgencyAnalyticsPage />, { [read]: { body: api.agencyAnalytics }, ...routes }, { kind: 'agency', role });
const text = (element: HTMLElement) => norm(element.textContent);
const rowNames = () => within(screen.getByRole('table')).getAllByRole('row').slice(1).map((row) => within(row).getByRole('link').textContent);

beforeEach(() => {
  vi.setSystemTime(new Date('2026-11-21T10:00:00Z'));
});
afterEach(() => {
  vi.useRealTimers();
  vi.mocked(saveBlob).mockClear();
});

describe('analytique de l’agence', () => {
  it('affiche les quatre indicateurs, l’occupation et les mandants sur 12 mois', async () => {
    const { calls, container } = render();
    await screen.findByRole('region', { name: 'Loyers encaissés' }, SLOW);

    expect(text(screen.getByRole('region', { name: 'Loyers encaissés' }))).toContain('158 400 €+4,2 % sur un an');
    expect(text(screen.getByRole('region', { name: 'Dépenses' }))).toContain('23 752 €15 % des loyers, hors honoraires');
    expect(text(screen.getByRole('region', { name: 'Taux de recouvrement' }))).toContain('98,6 %1 260 € dus à ce jour');
    expect(text(screen.getByRole('region', { name: 'Délai moyen de relocation' }))).toContain('12 jourssur 3 relocations');
    expect(norm(screen.getByRole('img', { name: /loués/ }).getAttribute('aria-label') ?? '')).toBe('100 % loués');
    expect(screen.getByText('13 lots occupés')).toBeTruthy();
    expect(screen.getByText('1 en préavis')).toBeTruthy();
    expect(screen.getByText('0 vacant')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Détail' }).getAttribute('href')).toBe('/analytique/occupation');
    expect(rowNames()).toEqual(['Marc Chevalier', 'Léa Vidal']);
    expect(screen.getByText('5 lots')).toBeTruthy();
    const call = calls.find((entry) => entry.path.endsWith('/agency-analytics'));
    expect(call?.search.get('from')).toBe('2025-12-01');
    expect(call?.search.get('to')).toBe('2026-11-21');
    await expectNoA11yViolations(container);
  });

  it('trie les mandants par colonne', async () => {
    render();
    await screen.findByRole('table', {}, SLOW);

    await userEvent.click(screen.getByRole('button', { name: 'Net' }));
    expect(rowNames()).toEqual(['Marc Chevalier', 'Léa Vidal']);
    await userEvent.click(screen.getByRole('button', { name: 'Net' }));
    expect(rowNames()).toEqual(['Léa Vidal', 'Marc Chevalier']);
  });

  it('filtre par mandant et par période', async () => {
    const { calls } = render();
    await screen.findByRole('table', {}, SLOW);

    const filters = within(screen.getByRole('region', { name: 'Filtres de l’analytique' }));
    await userEvent.click(filters.getByRole('button', { name: /^Mandant/ }));
    await userEvent.click(await screen.findByRole('checkbox', { name: /Léa Vidal/ }));
    await waitFor(() => { expect(calls.some((entry) => entry.search.get('mandant') === '0198a0a0-0000-7000-8000-0000000000c2')).toBe(true); }, SLOW);

    await userEvent.keyboard('{Escape}');
    await userEvent.click(filters.getByRole('button', { name: /^Période/ }));
    await userEvent.click(await screen.findByRole('checkbox', { name: /3 derniers mois/ }));
    await waitFor(() => { expect(calls.some((entry) => entry.search.get('from') === '2026-09-01')).toBe(true); }, SLOW);
  });

  it('exporte le rapport de la période affichée', async () => {
    const { calls } = render({ [csv]: { body: 'mandant;lots', headers: { 'Content-Type': 'text/csv; charset=UTF-8' } } });
    await screen.findByRole('table', {}, SLOW);

    await userEvent.click(await screen.findByRole('button', { name: 'Exporter le rapport' }));

    await waitFor(() => { expect(saveBlob).toHaveBeenCalledWith(expect.anything(), 'analytique-2025-12-01-2026-11-21.csv'); }, SLOW);
    expect(calls.find((entry) => entry.path.endsWith('/agency-analytics/export'))?.search.get('from')).toBe('2025-12-01');
  });

  it('ne propose pas l’export à un gestionnaire', async () => {
    render({}, 'manager');
    await screen.findByRole('table', {}, SLOW);

    expect(screen.queryByRole('button', { name: 'Exporter le rapport' })).toBeNull();
  });

  it('signale une panne sans afficher de chiffres', async () => {
    render({ [read]: problem(500, 'server_error', 'Erreur interne') });

    expect(await screen.findByText(/Impossible de charger l’analytique/, {}, SLOW)).toBeTruthy();
    expect(screen.queryByRole('region', { name: 'Loyers encaissés' })).toBeNull();
  });
});
