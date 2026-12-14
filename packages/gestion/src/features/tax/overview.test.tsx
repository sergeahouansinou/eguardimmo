import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { saveBlob } from '../finances/rent/download';
import { orgPath } from '../orgapi/testing';
import type { RecordedCall } from '../orgapi/testing';
import { TaxPage } from './TaxPage';
import * as api from './api/fixtures';
import { problem, renderTax, taxUrl } from './testing';

vi.mock('../finances/rent/download', () => ({ saveBlob: vi.fn(), safeFilename: (name: string) => name }));

const SLOW = { timeout: 4000 };
const agency = { kind: 'agency' as const };
const eur = (amount: number) => ({ amount, currency: 'EUR' });

const ready = {
  mandant: { id: api.IDS.mandant, name: 'Entreprise Dubois' }, statement: { id: api.IDS.statement, status: 'final', lock_version: 1 },
  gross: eur(6500000), deductible: eur(790000), net: eur(5710000), regime: 'real_2044', micro_eligible: true, warnings_count: 0, state: 'ready',
};
const pending = { mandant: { id: api.IDS.mandantTwo, name: 'Famille Kouassi' }, statement: null, gross: null, deductible: null, net: null, regime: null, micro_eligible: null, warnings_count: 0, state: 'to_generate' };

const overview = (rows: unknown[] = [ready, pending]) => ({
  data: rows,
  meta: {
    page: 1, per_page: 25, total: rows.length, last_page: 1, as_of: '2026-11-21', year: 2025, years: [2025], tabs: { all: rows.length, to_check: 0, sent: 0 },
    kpis: { gross: { amount: eur(6500000), mandants: 1 }, deductible: { amount: eur(790000) }, ready: { count: 1 }, to_check: { count: 0, warnings: 0 }, to_generate: { count: 1 } },
  },
});

const route = `GET ${taxUrl('/mandant-statements/overview')}`;
const publish = `POST ${taxUrl(`/mandant-statements/${api.IDS.statement}/publish`)}`;
const pdf = `GET ${taxUrl(`/mandant-statements/${api.IDS.statement}/pdf`)}`;
const served = (state: string | null) => overview([ready, pending].filter((row) => state === null || row.state === state));
const base = { [route]: (call: RecordedCall) => ({ body: served(call.search.get('state')) }), [`GET ${orgPath(api.IDS.org, '/mandates/mandants')}`]: { body: api.mandants } };
const text = () => document.body.textContent.replace(/\s/g, ' ');
const table = () => screen.findByRole('table', { name: 'Fiscalité des mandants' }, SLOW);

beforeEach(() => { vi.mocked(saveBlob).mockClear(); });

describe('fiscalité des mandants (agence)', () => {
  it('rend les indicateurs, les montants, le régime et l’état', async () => {
    renderTax(<TaxPage />, base, agency);
    const grid = await table();

    expect(within(grid).getByText('Entreprise Dubois')).toBeTruthy();
    expect(within(grid).getByText('Réel (2044)')).toBeTruthy();
    expect(within(grid).getByText('Micro-foncier possible')).toBeTruthy();
    expect(within(grid).getByText('Prêt')).toBeTruthy();
    expect(within(grid).getByText('À générer')).toBeTruthy();
    expect(text()).toContain('Revenus bruts 2025');
    expect(text()).toContain('65 000 €');
    expect(screen.getByRole('tab', { name: /Exercice 2025/ })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Tous les relevés' }).getAttribute('href')).toBe('/finances/fiscalite?vue=releves');
  });

  it('envoie au serveur la recherche, l’onglet et le tri', async () => {
    const { calls } = renderTax(<TaxPage />, base, agency);
    const sent = (key: string, value: string) => waitFor(() => { expect(calls.some((call) => call.search.get(key) === value)).toBe(true); }, SLOW);
    await table();

    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher un mandant' }), 'dubois');
    await sent('q', 'dubois');
    await userEvent.click(within(await table()).getByRole('button', { name: /Charges déductibles/ }));
    await sent('sort', 'deductible');
    await userEvent.click(screen.getByRole('button', { name: /À vérifier/ }));
    await sent('tab', 'to_check');
  });

  it('envoie les relevés prêts après confirmation, avec la version lue', async () => {
    const { callsTo } = renderTax(<TaxPage />, { ...base, [publish]: { body: { data: { ...api.statementDetail, status: 'published' } } } }, agency);
    await table();

    await userEvent.click(screen.getByRole('button', { name: 'Envoyer aux mandants' }));
    const dialog = await screen.findByRole('dialog', {}, SLOW);
    expect(within(dialog).getByText(/ne se retire pas/)).toBeTruthy();
    expect(callsTo('POST', taxUrl(`/mandant-statements/${api.IDS.statement}/publish`))).toHaveLength(0);
    await userEvent.click(within(dialog).getByRole('button', { name: 'Publier 1 relevé' }));

    expect(await within(dialog).findByText('Envoyé', {}, SLOW)).toBeTruthy();
    expect(callsTo('POST', taxUrl(`/mandant-statements/${api.IDS.statement}/publish`))[0]?.body).toEqual({ lock_version: 1 });
    expect(callsTo('GET', taxUrl('/mandant-statements/overview')).some((call) => call.search.get('state') === 'ready')).toBe(true);
  });

  it('dit pourquoi un envoi a échoué', async () => {
    renderTax(<TaxPage />, { ...base, [publish]: problem(409, 'tax_summary_not_publishable') }, agency);
    await table();

    await userEvent.click(screen.getByRole('button', { name: 'Envoyer aux mandants' }));
    const dialog = await screen.findByRole('dialog', {}, SLOW);
    await userEvent.click(within(dialog).getByRole('button', { name: 'Publier 1 relevé' }));

    expect(await within(dialog).findByText(/ne peut plus être publié/, {}, SLOW)).toBeTruthy();
    expect(within(dialog).getByText('Échec')).toBeTruthy();
  });

  it('télécharge un fichier par relevé généré, après la double authentification demandée', async () => {
    let count = 0;
    renderTax(<TaxPage />, {
      ...base,
      [pdf]: () => {
        count += 1;
        return count === 1 ? problem(403, 'reauthentication_required') : { file: { content: '%PDF-1.7', type: 'application/pdf' } };
      },
    }, agency);
    await table();

    await userEvent.click(screen.getByRole('button', { name: 'Exporter les aides à la déclaration' }));
    const proof = await screen.findByRole('dialog', { name: 'Confirmez votre identité' }, SLOW);
    await userEvent.type(within(proof).getByLabelText(/Code de double authentification/), '123456');
    await userEvent.click(within(proof).getByRole('button', { name: 'Confirmer' }));

    await waitFor(() => { expect(vi.mocked(saveBlob)).toHaveBeenCalledTimes(1); }, SLOW);
    expect(vi.mocked(saveBlob).mock.calls[0]?.[1]).toMatch(/^releve-fiscal-2025-entreprise-dubois-.+\.pdf$/);
  });

  it('signale un export incomplet', async () => {
    renderTax(<TaxPage />, { ...base, [pdf]: problem(429, 'too_many_requests') }, agency);
    await table();

    await userEvent.click(screen.getByRole('button', { name: 'Exporter les aides à la déclaration' }));

    expect(await screen.findByText('Export incomplet', {}, SLOW)).toBeTruthy();
    expect(text()).toContain('0 sur 1 fichiers téléchargés');
    expect(vi.mocked(saveBlob)).not.toHaveBeenCalled();
  });

  it('propose la génération pour le mandant sans relevé, déjà coché', async () => {
    renderTax(<TaxPage />, base, agency);
    await table();

    await userEvent.click(screen.getByRole('button', { name: 'Plus d’actions sur Famille Kouassi' }));
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Générer le relevé' }));
    const dialog = await screen.findByRole('dialog');

    expect((await within(dialog).findByLabelText<HTMLInputElement>('Famille Kouassi', {}, SLOW)).checked).toBe(true);
    expect(within(dialog).getByRole('button', { name: 'Générer 1 relevé' })).toBeTruthy();
  });

  it('laisse le gestionnaire envoyer sans exporter ni générer', async () => {
    renderTax(<TaxPage />, base, { ...agency, role: 'manager' });
    await table();

    await waitFor(() => { expect(screen.getByRole('button', { name: 'Envoyer aux mandants' })).toBeTruthy(); }, SLOW);
    expect(screen.queryByRole('button', { name: 'Exporter les aides à la déclaration' })).toBeNull();
    expect(screen.queryByRole('button', { name: 'Générer les relevés' })).toBeNull();
  });

  it('affiche la panne avec Réessayer', async () => {
    renderTax(<TaxPage />, { ...base, [route]: problem(429, 'too_many_requests') }, agency);
    expect(await screen.findByText('Impossible de charger la fiscalité', {}, SLOW)).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Réessayer' })).toBeTruthy();
  });
});
