import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import * as api from './api/responses.fixtures';
import { FeesPage } from './FeesPage';
import { MandantAccountPage } from './MandantAccountPage';
import { ownerFundsPaths } from './paths';
import { OVERVIEW_IDS, feesOverview, payoutDetail } from './overview/fixtures';
import { orgUrl, ownerFundsUrl, renderOwnerFunds, reportingUrl } from './testing';

const SLOW = { timeout: 4000 };
const feesUrl = ownerFundsUrl('/fees');
const accountUrl = ownerFundsUrl(`/mandants/${api.IDS.mandantA}/account`);
const holdsUrl = ownerFundsUrl('/holds');

const feesRoutes = (page: unknown = api.feesPage) => ({ [`GET ${feesUrl}`]: { body: page }, [`GET ${reportingUrl('/fees')}`]: { body: feesOverview } });
const detailUrl = reportingUrl(`/payouts/mandants/${api.IDS.mandantA}`);
const detailRoutes = () => ({ [`GET ${detailUrl}`]: { body: payoutDetail }, [`GET ${reportingUrl('/fees')}`]: { body: feesOverview } });
const rowsOf = (table: HTMLElement) => within(table).getAllByRole('row').slice(1).map((row) => norm(row.textContent));

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(new Date('2026-11-16T10:00:00Z'));
});

afterEach(() => { vi.useRealTimers(); });

describe('honoraires', () => {
  it('ventile les honoraires affichés en HT, TVA et TTC et renvoie vers le compte du mandant', async () => {
    renderOwnerFunds(<FeesPage />, feesRoutes());
    const table = await screen.findByRole('table', { name: 'Honoraires de gestion' }, SLOW);
    await waitFor(() => { expect(within(table).getByRole('link', { name: 'Awa Diallo' })).toBeTruthy(); }, SLOW);
    const breakdown = norm(screen.getByRole('region', { name: 'Ventilation des honoraires affichés' }).textContent);
    expect(breakdown).toContain('Honoraires HT146 €');
    expect(breakdown).toContain('TVA29,20 €');
    expect(breakdown).toContain('Honoraires TTC175,20 €');
    expect(within(table).getByRole('link', { name: 'Compte de Awa Diallo' }).getAttribute('href')).toBe(ownerFundsPaths.mandant(api.IDS.mandantA));
  });

  it('les onglets de période filtrent par mois courant et précédent côté serveur', async () => {
    const { callsTo } = renderOwnerFunds(<FeesPage />, feesRoutes());
    await screen.findByRole('table', { name: 'Honoraires de gestion' }, SLOW);
    expect(screen.getByRole('radio', { name: 'Tous les mois' }).getAttribute('aria-checked')).toBe('true');
    await userEvent.click(screen.getByRole('radio', { name: 'Novembre 2026' }));
    await waitFor(() => { expect(callsTo('GET', feesUrl).some((call) => call.search.get('month') === '2026-11')).toBe(true); });
    expect(screen.getByLabelText<HTMLInputElement>('Mois').value).toBe('2026-11');
    await userEvent.click(screen.getByRole('radio', { name: 'Octobre 2026' }));
    await waitFor(() => { expect(callsTo('GET', feesUrl).some((call) => call.search.get('month') === '2026-10')).toBe(true); });
    expect(screen.getByRole('radio', { name: 'Octobre 2026' }).getAttribute('aria-checked')).toBe('true');
  });

  it('affiche les relevés calculés par le serveur sans rien recalculer', async () => {
    const { container } = renderOwnerFunds(<FeesPage />, feesRoutes());
    const table = await screen.findByRole('table', { name: 'Honoraires de gestion' }, SLOW);
    await waitFor(() => { expect(within(table).getByRole('link', { name: 'Awa Diallo' })).toBeTruthy(); }, SLOW);
    const rows = rowsOf(table);
    expect(rows[0]).toContain('Octobre 2026');
    expect(rows[0]).toContain('1 200 €');
    expect(rows[0]).toContain('96 €');
    expect(rows[0]).toContain('19,20 €');
    expect(rows[0]).toContain('115,20 €');
    expect(rows[0]).toContain('8');
    expect(rows[1]).toContain('Minimum appliqué');
    expect(rows[1]).toContain('15 €');
    expect(rows[1]).toContain('Pas encore facturée');
    await expectNoA11yViolations(container);
  });

  it('renvoie vers la facture d’honoraires émise', async () => {
    renderOwnerFunds(<FeesPage />, feesRoutes());
    const link = await screen.findByRole('link', { name: /Facture d’honoraires de Awa Diallo/ }, SLOW);
    expect(link.getAttribute('href')).toBe(ownerFundsPaths.invoice(api.IDS.invoice));
  });

  it('filtre par mois côté serveur', async () => {
    const { callsTo } = renderOwnerFunds(<FeesPage />, feesRoutes());
    await screen.findByRole('table', { name: 'Honoraires de gestion' }, SLOW);
    const field = screen.getByLabelText('Mois');
    await userEvent.type(field, '2026-10');
    await waitFor(() => { expect(callsTo('GET', feesUrl).some((call) => call.search.get('month') === '2026-10')).toBe(true); });
  });

  it('affiche l’état vide', async () => {
    renderOwnerFunds(<FeesPage />, feesRoutes(api.feesEmpty));
    expect(await screen.findByText('Aucun honoraire calculé', {}, SLOW)).toBeTruthy();
  });

  it('affiche l’erreur de chargement', async () => {
    renderOwnerFunds(<FeesPage />, { [`GET ${feesUrl}`]: { status: 500, body: { detail: 'panne' } } });
    expect(await screen.findByRole('alert', {}, SLOW)).toBeTruthy();
  });

  it('une organisation non agence n’accède pas aux honoraires', async () => {
    renderOwnerFunds(<FeesPage />, {}, { kind: 'individual' });
    expect(await screen.findByText(/réservés aux organisations de type agence/)).toBeTruthy();
  });
});

describe('honoraires par mandant', () => {
  it('résume le mois et liste une ligne par mandat avec le total du serveur', async () => {
    const { container, callsTo } = renderOwnerFunds(<FeesPage />, feesRoutes());
    const table = await screen.findByRole('table', { name: 'Honoraires par mandant' }, SLOW);
    const rows = rowsOf(table);
    expect(rows[0]).toContain('Awa Diallo');
    expect(rows[0]).toContain('7 % TTC');
    expect(rows[0]).toContain('96 €');
    expect(rows[0]).toContain('Retenus le 05/12');
    expect(rows[1]).toContain('Forfait 50 €');
    expect(rows[1]).toContain('Relevé posé');
    expect(rows[2]).toContain('156 €');
    expect(norm(screen.getByRole('region', { name: 'Honoraires de novembre' }).textContent)).toContain('156 €');
    expect(norm(screen.getByRole('region', { name: 'Honoraires hors taxe' }).textContent)).toContain('TVA 20 % : 26 €');
    expect(norm(screen.getByRole('region', { name: 'À prélever après encaissement' }).textContent)).toContain('1 lot non encaissé');
    expect(norm(screen.getByRole('region', { name: 'Barème appliqué' }).textContent)).toContain('1 sur 2 au même barème');
    expect(screen.getByRole('link', { name: 'Modifier le barème' }).getAttribute('href')).toBe(ownerFundsPaths.simulation);
    expect(callsTo('GET', reportingUrl('/fees'))[0]?.search.get('month')).toBe('2026-11');
    await expectNoA11yViolations(container);
  });

  it('interroge l’année entière depuis l’onglet « Année »', async () => {
    const { callsTo } = renderOwnerFunds(<FeesPage />, feesRoutes());
    await userEvent.click(await screen.findByRole('tab', { name: 'Année 2026' }, SLOW));
    await waitFor(() => { expect(callsTo('GET', reportingUrl('/fees')).some((call) => call.search.get('year') === '2026')).toBe(true); });
  });
});

describe('compte d’un mandant', () => {
  const accountRoutes = (account: unknown = api.account, batch: { data: { id: string } } | null = null) => ({
    [`GET ${accountUrl}`]: { body: account },
    [`GET ${ownerFundsUrl('/batches')}`]: { body: batch ? { ...api.batchesPage, data: [batch.data] } : api.batchesEmpty },
    ...(batch ? { [`GET ${ownerFundsUrl(`/batches/${batch.data.id}`)}`]: { body: batch } } : {}),
    [`GET ${holdsUrl}`]: { body: api.holdsEmpty },
    [`GET ${feesUrl}`]: { body: api.feesPage },
  });

  it('affiche le dû, les virements en cours, les honoraires, le net et le IBAN masqué', async () => {
    const { container } = renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, accountRoutes());
    const region = await screen.findByRole('region', { name: 'Compte du mandant' }, SLOW);
    const text = norm(region.textContent);
    expect(text).toContain('1 200 €');
    expect(text).toContain('450 €');
    expect(text).toContain('96 €');
    expect(text).toContain('36 €');
    expect(text).toContain('1 068 €');
    expect(text).toContain('IBAN •••• 4321');
    expect(container.textContent).not.toMatch(/FR76/);
    await waitFor(() => { expect(screen.getByRole('heading', { name: 'Reversement, Awa Diallo' })).toBeTruthy(); }, SLOW);
    await expectNoA11yViolations(container);
  });

  it('résume le mois en cartes : encaissé, honoraires, net à reverser, date', async () => {
    renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, { ...accountRoutes(), ...detailRoutes() });
    expect(norm((await screen.findByRole('region', { name: 'Loyers encaissés' }, SLOW)).textContent)).toContain('sur 1 400 € appelés');
    await waitFor(() => { expect(norm(screen.getByRole('region', { name: 'Honoraires, 7 % TTC' }).textContent)).toContain('96 €'); }, SLOW);
    expect(norm(screen.getByRole('region', { name: 'Net à reverser' }).textContent)).toContain('1 068 €');
    expect(norm(screen.getByRole('region', { name: 'Date' }).textContent)).toContain('05/12/2026');
    expect(screen.getByRole('heading', { level: 1 }).textContent).toContain('À reverser le 05/12/2026');
    expect(screen.queryByRole('link', { name: /lot en préparation|Inclure dans le lot/ })).toBeNull();
  });

  it('détaille les lots, le calcul, le bénéficiaire et les reversements précédents', async () => {
    const { callsTo } = renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, { ...accountRoutes(), ...detailRoutes() });
    const units = await screen.findByRole('table', { name: 'Détail par lot' }, SLOW);
    expect(rowsOf(units)[0]).toContain('Apt 3B, 64 m²');
    expect(rowsOf(units)[0]).toContain('Karim Benali');
    expect(rowsOf(units)[2]).toContain('1 104 €');
    expect(screen.getByText(/Studio 4 n’est pas entièrement encaissé/)).toBeTruthy();
    const calculation = norm(screen.getByRole('region', { name: 'Calcul du reversement' }).textContent);
    expect(calculation).toContain('Honoraires HT−80 €');
    expect(calculation).toContain('TVA 20 %−16 €');
    expect(calculation).toContain('Travaux déduits−36 €');
    expect(calculation).toContain('Net du mois1 068 €');
    expect(norm(screen.getByRole('region', { name: 'Bénéficiaire' }).textContent)).toContain('IBAN •••• 4321');
    const previous = screen.getByRole('region', { name: 'Reversements précédents' });
    expect(within(previous).getByRole('link', { name: 'Tout voir, 5' }).getAttribute('href')).toBe(`${ownerFundsPaths.payouts}?onglet=reverses&mandant=${api.IDS.mandantA}`);
    expect(callsTo('GET', detailUrl)[0]?.search.get('month')).toBe('2026-11');
  });

  it('télécharge le décompte depuis le compte rendu du mois', async () => {
    const createObjectURL = vi.fn(() => 'blob:decompte');
    Object.assign(URL, { createObjectURL, revokeObjectURL: vi.fn() });
    const click = vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(() => undefined);
    const pdfUrl = orgUrl(`/reporting/management-reports/${OVERVIEW_IDS.report}/pdf`);
    const { callsTo } = renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, { ...accountRoutes(), ...detailRoutes(), [`GET ${pdfUrl}`]: { file: { type: 'application/pdf', content: '%PDF-1.7' } } });
    await userEvent.click(await screen.findByRole('button', { name: 'Télécharger le décompte' }, SLOW));
    await waitFor(() => { expect(click).toHaveBeenCalled(); });
    expect(callsTo('GET', pdfUrl)).toHaveLength(1);
    click.mockRestore();
  });

  it('un mandant exclu à la main du lot en préparation propose « Inclure dans le lot »', async () => {
    renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantB} />, {
      ...accountRoutes({ data: { ...api.evaluationB, exclusion_reason: null } }, api.batchDraftManualExclusion),
      [`GET ${ownerFundsUrl(`/mandants/${api.IDS.mandantB}/account`)}`]: { body: { data: api.evaluationB } },
    });
    const link = await screen.findByRole('link', { name: 'Inclure dans le lot' }, SLOW);
    expect(link.getAttribute('href')).toBe(ownerFundsPaths.batch(api.IDS.batchDraft));
  });

  it('un mandant déjà inclus renvoie vers le lot en préparation', async () => {
    renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, accountRoutes(api.account, api.batchDraft));
    const link = await screen.findByRole('link', { name: 'Voir le lot en préparation' }, SLOW);
    expect(link.getAttribute('href')).toBe(ownerFundsPaths.batch(api.IDS.batchDraft));
    expect(screen.queryByRole('link', { name: 'Inclure dans le lot' })).toBeNull();
  });

  it('un mandant non reversible affiche son motif', async () => {
    const blocked = { data: { ...api.evaluationB, mandant_party_id: api.IDS.mandantA } };
    renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, accountRoutes(blocked));
    expect(await screen.findByText('Ce mandant n’est pas reversible', {}, SLOW)).toBeTruthy();
    expect(screen.getByText('Aucun compte valide')).toBeTruthy();
  });

  it('un blocage total est affiché', async () => {
    renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, accountRoutes({ data: { ...api.evaluationA, full_hold: true, net_payable: api.eur(0) } }));
    expect((await screen.findAllByText('Blocage total', {}, SLOW)).length).toBeGreaterThan(0);
  });

  it('pose une retenue depuis le compte', async () => {
    const { callsTo } = renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, { ...accountRoutes(), [`POST ${holdsUrl}`]: { status: 201, body: api.holdCreated } });
    await userEvent.click(await screen.findByRole('button', { name: 'Plus d’actions sur le reversement' }, SLOW));
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Poser une retenue' }));
    await userEvent.click(await screen.findByRole('button', { name: 'Poser la retenue' }));
    await waitFor(() => { expect(callsTo('POST', holdsUrl)).toHaveLength(1); });
    expect(callsTo('POST', holdsUrl)[0]?.body).toMatchObject({ mandant_party_id: api.IDS.mandantA });
  });

  it('un mandant inconnu est introuvable', async () => {
    renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, { ...accountRoutes(), [`GET ${accountUrl}`]: { status: 404, body: api.problemMandantNotFound } });
    expect(await screen.findByText('Ce mandant n’existe pas dans votre organisation.', {}, SLOW)).toBeTruthy();
  });

  it('sans rôle connu, le compte du mandant reste fermé', async () => {
    renderOwnerFunds(<MandantAccountPage id={api.IDS.mandantA} />, {}, { role: null });
    expect(await screen.findByText(/réservés aux organisations de type agence/)).toBeTruthy();
    expect(screen.queryByRole('button', { name: 'Poser une retenue' })).toBeNull();
  });
});
