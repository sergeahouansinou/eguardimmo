import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { downloadCsv } from '../../locataires/kit/csv';
import { AgencyExpensesRoute } from './overview/AgencyExpensesRoute';
import { AgencyExercisesRoute } from './overview/AgencyExercisesRoute';
import * as api from './api/responses.fixtures';
import { chargesUrl, problem, renderCharges } from './testing';

vi.mock('../../locataires/kit/csv', async (original) => ({ ...(await original<typeof import('../../locataires/kit/csv')>()), downloadCsv: vi.fn() }));

const SLOW = { timeout: 4000 };
const id = (suffix: string) => `01a27415-a453-724e-a586-${suffix.padStart(12, '0')}`;
const paging = (total: number) => ({ page: 1, per_page: 25, total, last_page: 1, as_of: '2026-11-21' });
const eur = (amount: number) => ({ amount, currency: 'EUR' });

const paid = {
  source: 'expense', id: id('1'), intervention: null, date: '2026-11-21', due_on: null, reference: 'F-64ab3e', supplier: { id: null, name: 'Ascenseurs du Nord' },
  property: { id: id('2'), name: 'Résidence Fernandez' }, unit: { id: id('3'), reference: 'LOT-23620' }, mandant: { id: id('4'), name: 'Anne Leleu' }, category: { id: id('5'), label: 'Entretien' },
  amount: eur(24000), outstanding: null, recoverable: { state: 'partial', amount: eur(12000), rubric: 'cleaning' }, state: 'paid', settlement: 'paid_by_owner', lock_version: 1,
};
const invoice = {
  ...paid, source: 'supplier_invoice', id: id('6'), intervention: { id: id('7'), title: 'Fuite sous l’évier' }, date: '2026-11-20', reference: 'F-1faf7d',
  supplier: { id: id('8'), name: 'Ramonage du Port SARL' }, amount: eur(34010), outstanding: eur(34010), recoverable: null, state: 'to_pay', settlement: null, lock_version: null,
};
const expenses = (rows: unknown[] = [paid, invoice]) => ({
  data: rows,
  meta: {
    ...paging(rows.length), tabs: { all: rows.length, to_approve: 0, to_pay: 1, paid: 1 },
    kpis: { spent: { month: '2026-11', amount: eur(24000), count: 1 }, to_pay: { amount: eur(34010), count: 1 }, to_approve: { amount: eur(0), count: 0 }, recoverable: { month: '2026-11', amount: eur(12000) } },
    totals: { amount: eur(58010) },
    choices: { categories: [{ id: id('5'), label: 'Entretien' }], properties: [{ id: id('2'), label: 'Résidence Fernandez' }], mandants: [{ id: id('4'), label: 'Anne Leleu' }], suppliers: [{ id: id('8'), label: 'Ramonage du Port SARL' }] },
  },
});

const statement = {
  id: id('11'), exercise_id: id('12'), number: null, lease: { id: id('13'), reference: 'BL-2026-34005' }, tenant: { id: id('14'), name: 'Adèle Riou' }, unit: { id: id('3'), reference: 'LOT-79633' },
  property: { id: id('2'), name: 'Résidence Lacombe' }, mandant: null, period: { start: '2026-01-01', end: '2026-11-01' }, provisions: eur(5000), actual: eur(80000), balance: eur(75000), state: 'draft', status: 'computed', settlement: null, lock_version: 1,
};
const refund = { ...statement, id: id('15'), unit: { id: id('16'), reference: 'LOT-10000' }, tenant: { id: id('17'), name: 'Julie Marchand' }, provisions: eur(9000), actual: eur(1320), balance: eur(-7680), state: 'sent', status: 'issued' };
const statements = (rows: unknown[] = [statement, refund]) => ({
  data: rows,
  meta: {
    ...paging(rows.length), year: 2025, years: [2025, 2024], tabs: { all: rows.length, draft: 1, sent: 1, settled: 0 },
    kpis: { statements: { count: 2, sent: 1, settled: 0 }, to_claim: { amount: eur(75000), count: 1 }, to_refund: { amount: eur(7680), count: 1 }, drafts: { count: 1, units: ['LOT-79633'] } },
    choices: { properties: [{ id: id('2'), label: 'Résidence Lacombe' }], mandants: [] },
  },
});

const expenseRoute = `GET ${chargesUrl('/expenses/overview')}`;
const statementRoute = `GET ${chargesUrl('/statements/overview')}`;
const text = () => document.body.textContent.replace(/\s/g, ' ');

beforeEach(() => { vi.mocked(downloadCsv).mockClear(); });

describe('dépenses de l’agence', () => {
  it('rend les indicateurs, les onglets et les lignes servis par l’API', async () => {
    const { callsTo } = renderCharges(<AgencyExpensesRoute />, { [expenseRoute]: { body: expenses() } });

    const table = await screen.findByRole('table', { name: 'Dépenses' }, SLOW);
    expect(within(table).getByText('Ascenseurs du Nord')).toBeTruthy();
    expect(within(table).getByText('Partiel')).toBeTruthy();
    expect(within(table).getByText('Payée')).toBeTruthy();
    expect(text()).toContain('Dépensé en novembre');
    expect(text()).toContain('340,10 €');
    expect(screen.getByRole('tab', { name: /Toutes/ }).textContent).toContain('2');
    expect(screen.getByRole('button', { name: /Exporter/ })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Nouvelle dépense' })).toBeTruthy();
    expect(callsTo('GET', chargesUrl('/expenses/overview'))[0]?.search.get('sort')).toBe('date');
  });

  it('envoie au serveur l’onglet, la recherche, le tri et le règlement', async () => {
    const { calls } = renderCharges(<AgencyExpensesRoute />, { [expenseRoute]: { body: expenses() } });
    const sent = (key: string, value: string) => waitFor(() => { expect(calls.some((call) => call.search.get(key) === value)).toBe(true); }, SLOW);
    await screen.findByRole('table', { name: 'Dépenses' }, SLOW);

    await userEvent.click(screen.getByRole('button', { name: /À payer/ }));
    await sent('tab', 'to_pay');
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher une dépense' }), 'ramonage');
    await sent('q', 'ramonage');
    await userEvent.click(screen.getByRole('button', { name: /Montant TTC/ }));
    await sent('sort', 'amount');
    await userEvent.click(screen.getByRole('button', { name: /Plus de filtres/ }));
    await userEvent.click(await screen.findByText('Payée par le mandant'));
    await sent('settlement', 'paid_by_owner');
  });

  it('totalise la sélection en unités mineures et l’exporte', async () => {
    renderCharges(<AgencyExpensesRoute />, { [expenseRoute]: { body: expenses() } });
    await screen.findByRole('table', { name: 'Dépenses' }, SLOW);

    await userEvent.click(screen.getByRole('checkbox', { name: /Sélectionner Ascenseurs du Nord/ }));
    await userEvent.click(screen.getByRole('checkbox', { name: /Sélectionner Ramonage du Port/ }));
    expect(text()).toContain('580,10 €');
    await userEvent.click(screen.getByRole('button', { name: 'Exporter la sélection' }));
    expect(vi.mocked(downloadCsv).mock.calls[0]?.[0]).toBe('depenses-selection-2026-11-21.csv');
    expect(vi.mocked(downloadCsv).mock.calls[0]?.[1]).toContain('Ramonage du Port SARL');
  });

  it('retire l’export au gestionnaire', async () => {
    renderCharges(<AgencyExpensesRoute />, { [expenseRoute]: { body: expenses() } }, { role: 'manager' });
    await screen.findByRole('table', { name: 'Dépenses' }, SLOW);
    expect(screen.queryByRole('button', { name: /Exporter/ })).toBeNull();
    await userEvent.click(screen.getByRole('checkbox', { name: /Sélectionner Ascenseurs du Nord/ }));
    expect(screen.queryByRole('button', { name: 'Exporter la sélection' })).toBeNull();
  });

  it('dit qu’aucune dépense n’est enregistrée', async () => {
    renderCharges(<AgencyExpensesRoute />, { [expenseRoute]: { body: expenses([]) } });
    expect(await screen.findByText('Aucune dépense enregistrée', {}, SLOW)).toBeTruthy();
  });

  it('affiche la panne avec un bouton Réessayer', async () => {
    renderCharges(<AgencyExpensesRoute />, { [expenseRoute]: problem(429, 'too_many_requests') });
    expect(await screen.findByText('Impossible de charger les dépenses', {}, SLOW)).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Réessayer' })).toBeTruthy();
    expect(screen.queryByText('Aucune dépense enregistrée')).toBeNull();
  });

  it('garde la liste complète des pièces sous ?vue=pieces', async () => {
    const { calls } = renderCharges(<AgencyExpensesRoute />, { [`GET ${chargesUrl('/expenses')}`]: { body: api.page([]) } }, { search: 'vue=pieces' });
    await waitFor(() => { expect(calls.some((call) => call.path === chargesUrl('/expenses'))).toBe(true); }, SLOW);
    expect(calls.some((call) => call.path === chargesUrl('/expenses/overview'))).toBe(false);
  });
});

describe('régularisations de l’agence', () => {
  it('rend les décomptes avec leur solde signé et les indicateurs', async () => {
    renderCharges(<AgencyExercisesRoute />, { [statementRoute]: { body: statements() } });

    const table = await screen.findByRole('table', { name: 'Régularisations de charges' }, SLOW);
    expect(table.textContent.replace(/\s/g, ' ')).toContain('À réclamer 750 €');
    expect(table.textContent.replace(/\s/g, ' ')).toContain('À rembourser 76,80 €');
    expect(within(table).getByText('Brouillon')).toBeTruthy();
    expect(within(table).getByText('Envoyé')).toBeTruthy();
    expect(screen.getByRole('tab', { name: /Exercice 2025/ })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Clés de répartition' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Nouvelle régularisation' })).toBeTruthy();
  });

  it('filtre par onglet et trie par charges réelles', async () => {
    const { calls } = renderCharges(<AgencyExercisesRoute />, { [statementRoute]: { body: statements() } });
    const sent = (key: string, value: string) => waitFor(() => { expect(calls.some((call) => call.search.get(key) === value)).toBe(true); }, SLOW);
    await screen.findByRole('table', { name: 'Régularisations de charges' }, SLOW);

    await userEvent.click(screen.getByRole('tab', { name: /Brouillons/ }));
    await sent('tab', 'draft');
    await userEvent.click(screen.getByRole('button', { name: /Charges réelles/ }));
    await sent('sort', 'actual');
  });

  it('exporte toutes les lignes filtrées', async () => {
    renderCharges(<AgencyExercisesRoute />, { [statementRoute]: { body: statements() } });
    await screen.findByRole('table', { name: 'Régularisations de charges' }, SLOW);

    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));
    await waitFor(() => { expect(vi.mocked(downloadCsv)).toHaveBeenCalledTimes(1); }, SLOW);
    expect(vi.mocked(downloadCsv).mock.calls[0]?.[0]).toBe('regularisations-2025.csv');
    expect(vi.mocked(downloadCsv).mock.calls[0]?.[1]).toContain('Julie Marchand');
  });

  it('garde la liste des exercices sous ?vue=exercices', async () => {
    renderCharges(<AgencyExercisesRoute />, { [`GET ${chargesUrl('/exercises')}`]: { body: api.page([]) } }, { search: 'vue=exercices' });
    expect(await screen.findByRole('heading', { level: 1 }, SLOW)).toBeTruthy();
    expect(screen.queryByRole('table', { name: 'Régularisations de charges' })).toBeNull();
  });
});
