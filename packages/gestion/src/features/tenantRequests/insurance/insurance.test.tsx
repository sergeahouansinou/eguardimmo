import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { IDS } from '../testing/fixtures';
import { orgUrl, problem, renderTenantRequests } from '../testing/render';
import type { MockRoute } from '../testing/render';
import { createApiInsuranceSource } from './api';
import { SUBMISSION_IDS, overview, registerMissing, registerPage, registerReminded, submissionAccepted, submissionRejected } from './fixtures';
import { InsurancePage } from './InsurancePage';
import { LeaseInsuranceCard } from './LeaseInsuranceCard';
import { InsuranceSourceProvider, useInsuranceSource } from './source';

const SLOW = { timeout: 4000 };
const listUrl = orgUrl('/insurance-submissions');
const acceptUrl = `${listUrl}/${SUBMISSION_IDS.pending}/accept`;
const rejectUrl = `${listUrl}/${SUBMISSION_IDS.pending}/reject`;
const reminderUrl = orgUrl(`/leases/${IDS.lease}/insurance/reminder`);
const overviewUrl = orgUrl(`/leases/${IDS.lease}/insurance`);
const fileUrl = orgUrl(`/insurance-submissions/${SUBMISSION_IDS.pending}/download`);

function renderInsurance(ui: 'page' | 'card', routes: Record<string, MockRoute>, options: { role?: string | null } = {}) {
  return renderTenantRequests(
    (context) => (
      <InsuranceSourceProvider source={createApiInsuranceSource(context)}>
        {ui === 'page' ? <InsurancePage /> : <LeaseInsuranceCard leaseId={IDS.lease} />}
      </InsuranceSourceProvider>
    ),
    routes,
    options,
  );
}

const registerUrl = orgUrl('/reporting/insurances');
const bulkUrl = orgUrl('/insurance-reminders');
const TABLE = 'Assurances des locataires';

const registerRoute = (data: readonly unknown[] = [registerMissing, registerReminded], meta: Record<string, unknown> = {}): Record<string, MockRoute> => ({ [`GET ${registerUrl}`]: { body: registerPage(data, meta) } });

const findTable = () => screen.findByRole('table', { name: TABLE }, SLOW);

async function chooseAction(user: ReturnType<typeof userEvent.setup>, tenant: string, action: RegExp) {
  await user.click(await screen.findByRole('button', { name: `Plus d’actions, ${tenant}` }, SLOW));
  await user.click(await screen.findByRole('menuitem', { name: action }));
}

describe('assurances : registre', () => {
  it('affiche les indicateurs, les onglets, les colonnes de la planche et les lignes', async () => {
    const { container, callsTo } = renderInsurance('page', registerRoute());
    const table = await findTable();
    expect(within(table).getAllByRole('columnheader').map((cell) => cell.textContent)).toEqual(['Tout sélectionner', 'Locataire', 'Bien', 'Assureur', 'Échéance', 'État', 'Actions']);
    expect(screen.getByRole('tab', { name: /^À traiter/ }).textContent).toContain('3');
    expect(screen.getByRole('tab', { name: /^Toutes/ }).textContent).toContain('14');
    expect(screen.getByRole('button', { name: /^Manquantes/ }).textContent).toContain('Awa Diallo, Marc Chevalier');
    expect(screen.getByRole('region', { name: 'À jour' }).textContent).toContain('12sur 14 baux');
    expect(screen.getByRole('region', { name: 'Expirent sous 30 jours' }).textContent).toContain('Léa Vidal');
    expect(screen.getByRole('region', { name: 'Relances envoyées' }).textContent).toContain('3ce mois-ci');
    expect(within(table).getByText('Manquante')).toBeTruthy();
    expect(within(table).getByText('Refusée, manquante')).toBeTruthy();
    expect(within(table).getByText('Attestation à examiner')).toBeTruthy();
    expect(within(table).getAllByText('5 rue Vendôme')).toHaveLength(2);
    const [first] = callsTo('GET', registerUrl);
    expect(first?.search.get('view')).toBe('to_process');
    expect(first?.search.get('sort')).toBe('tenant');
    expect(first?.search.get('per_page')).toBe('25');
    await expectNoA11yViolations(container);
  });

  it('filtre, cherche, trie et change d’onglet côté serveur', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderInsurance('page', registerRoute());
    const table = await findTable();
    const sent = (key: string, value: string) => waitFor(() => { expect(callsTo('GET', registerUrl).some((call) => call.search.get(key) === value)).toBe(true); }, SLOW);
    await user.click(screen.getByRole('tab', { name: /^Toutes/ }));
    await sent('view', 'all');
    await user.click(within(table).getByRole('button', { name: 'Échéance' }));
    await sent('sort', 'ends_on');
    await user.click(screen.getByRole('button', { name: 'État' }));
    await user.click(await screen.findByRole('checkbox', { name: 'Manquante' }));
    await sent('state', 'missing');
    await user.keyboard('{Escape}');
    await user.type(screen.getByRole('searchbox', { name: 'Rechercher une assurance' }), 'maif');
    await sent('q', 'maif');
  });

  it('accepte l’attestation déposée après confirmation', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderInsurance('page', { ...registerRoute(), [`POST ${acceptUrl}`]: { body: { data: submissionAccepted } } });
    await chooseAction(user, 'Awa Diallo', /Accepter l’attestation/);
    const dialog = await screen.findByRole('dialog', { name: 'Accepter cette attestation ?' });
    expect(within(dialog).getByText(/pièce de conformité/)).toBeTruthy();
    await user.click(within(dialog).getByRole('button', { name: 'Accepter l’attestation' }));
    await waitFor(() => { expect(callsTo('POST', acceptUrl)).toHaveLength(1); }, SLOW);
    expect(callsTo('POST', acceptUrl)[0]?.body).toEqual({});
  });

  it('traduit le refus 409 d’un dépôt déjà traité', async () => {
    const user = userEvent.setup();
    renderInsurance('page', { ...registerRoute(), [`POST ${acceptUrl}`]: problem(409, 'insurance_submission_not_pending', 'English detail') });
    await chooseAction(user, 'Awa Diallo', /Accepter l’attestation/);
    const dialog = await screen.findByRole('dialog', { name: 'Accepter cette attestation ?' });
    await user.click(within(dialog).getByRole('button', { name: 'Accepter l’attestation' }));
    expect(await within(dialog).findByText(/a déjà été traité/, {}, SLOW)).toBeTruthy();
    expect(within(dialog).queryByText('English detail')).toBeNull();
  });

  it('refuse avec le motif de la liste fermée et la note, corps exact', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderInsurance('page', { ...registerRoute(), [`POST ${rejectUrl}`]: { body: { data: submissionRejected } } });
    await chooseAction(user, 'Awa Diallo', /Refuser l’attestation/);
    const dialog = await screen.findByRole('dialog', { name: /Refuser l’attestation de Awa Diallo/ });
    await user.click(within(dialog).getByRole('combobox', { name: /Motif du refus/ }));
    await user.click(await screen.findByRole('option', { name: 'Adresse du logement différente' }));
    await user.type(within(dialog).getByLabelText('Note pour le locataire'), 'Adresse de Lyon');
    expect(within(dialog).getByText('15 / 500 caractères')).toBeTruthy();
    await user.click(within(dialog).getByRole('button', { name: 'Refuser l’attestation' }));
    await waitFor(() => { expect(callsTo('POST', rejectUrl)).toHaveLength(1); }, SLOW);
    expect(callsTo('POST', rejectUrl)[0]?.body).toEqual({ reason: 'wrong_address', note: 'Adresse de Lyon' });
  });

  it('exige un motif et borne la note à 500 caractères, sans appel', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderInsurance('page', registerRoute());
    await chooseAction(user, 'Awa Diallo', /Refuser l’attestation/);
    const dialog = await screen.findByRole('dialog', { name: /Refuser l’attestation de Awa Diallo/ });
    await user.click(within(dialog).getByRole('button', { name: 'Refuser l’attestation' }));
    expect(await within(dialog).findByText('Choisissez le motif du refus.')).toBeTruthy();
    await user.click(within(dialog).getByRole('combobox', { name: /Motif du refus/ }));
    await user.click(await screen.findByRole('option', { name: 'Autre motif' }));
    await user.click(within(dialog).getByLabelText('Note pour le locataire'));
    await user.paste('x'.repeat(501));
    await user.click(within(dialog).getByRole('button', { name: 'Refuser l’attestation' }));
    expect(await within(dialog).findByText('La note ne peut pas dépasser 500 caractères.')).toBeTruthy();
    expect(callsTo('POST', rejectUrl)).toHaveLength(0);
  });

  it('affiche l’attestation dans un dialogue sans passer par dangerouslySetInnerHTML', async () => {
    const user = userEvent.setup();
    URL.createObjectURL = () => 'blob:attestation';
    URL.revokeObjectURL = () => undefined;
    const { callsTo } = renderInsurance('page', { ...registerRoute(), [`GET ${fileUrl}`]: { file: { type: 'application/pdf', content: '%PDF-1.4' } } });
    await chooseAction(user, 'Awa Diallo', /Voir l’attestation/);
    const frame = await screen.findByTitle('Attestation d’assurance déposée par le locataire', {}, SLOW);
    expect(frame.tagName).toBe('IFRAME');
    expect(callsTo('GET', fileUrl)).toHaveLength(1);
  });

  it('relance un bail et traduit le 429', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderInsurance('page', { ...registerRoute(), [`POST ${reminderUrl}`]: problem(429, 'insurance_reminder_too_soon', 'English detail') });
    await chooseAction(user, 'Awa Diallo', /Réclamer l’attestation/);
    const dialog = await screen.findByRole('dialog', { name: 'Relancer les locataires de ce bail ?' });
    await user.click(within(dialog).getByRole('button', { name: 'Envoyer la relance' }));
    expect(await within(dialog).findByText(/Une relance a déjà été envoyée/, {}, SLOW)).toBeTruthy();
    expect(callsTo('POST', reminderUrl)).toHaveLength(1);
  });

  it('indique la date de la prochaine relance possible au lieu de relancer', async () => {
    const user = userEvent.setup();
    renderInsurance('page', registerRoute());
    await user.click(await screen.findByRole('button', { name: 'Plus d’actions, Marc Chevalier' }, SLOW));
    const item = await screen.findByRole('menuitem', { name: 'Relance possible le 17/12/2026' });
    expect(item.getAttribute('aria-disabled')).toBe('true');
    expect(screen.queryByRole('menuitem', { name: /Accepter/ })).toBeNull();
  });

  it('réclame les attestations manquantes en une fois et rend compte des baux ignorés', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderInsurance('page', {
      ...registerRoute(),
      [`POST ${bulkUrl}`]: { status: 202, body: { data: { sent: [IDS.lease], skipped: [{ lease_id: IDS.leaseB, code: 'insurance_reminder_too_soon' }] } } },
    });
    await user.click(await screen.findByRole('button', { name: 'Réclamer les attestations' }, SLOW));
    const dialog = await screen.findByRole('dialog', { name: 'Réclamer les attestations ?' });
    expect(within(dialog).getByText(/de 2 baux/)).toBeTruthy();
    await user.click(within(dialog).getByRole('button', { name: 'Envoyer les relances' }));
    await waitFor(() => { expect(callsTo('POST', bulkUrl)).toHaveLength(1); }, SLOW);
    expect(callsTo('POST', bulkUrl)[0]?.body).toEqual({ lease_ids: [IDS.lease, IDS.leaseB] });
    expect(await screen.findByText(/1 relance envoyée\. 1 bail non relancé : relance de moins de 7 jours\./, {}, SLOW)).toBeTruthy();
  });

  it('réclame la seule sélection', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderInsurance('page', { ...registerRoute(), [`POST ${bulkUrl}`]: { status: 202, body: { data: { sent: [IDS.lease], skipped: [] } } } });
    await user.click(await screen.findByRole('checkbox', { name: 'Sélectionner Awa Diallo' }, SLOW));
    const bar = screen.getByRole('region', { name: 'Actions groupées' });
    await user.click(within(bar).getByRole('button', { name: 'Réclamer les attestations' }));
    await user.click(within(await screen.findByRole('dialog', { name: 'Réclamer les attestations ?' })).getByRole('button', { name: 'Envoyer les relances' }));
    await waitFor(() => { expect(callsTo('POST', bulkUrl)[0]?.body).toEqual({ lease_ids: [IDS.lease] }); }, SLOW);
  });

  it('exporte en CSV toutes les pages de la liste filtrée', async () => {
    const user = userEvent.setup();
    const exported: Blob[] = [];
    URL.createObjectURL = (blob: Blob) => { exported.push(blob); return 'blob:export'; };
    URL.revokeObjectURL = () => undefined;
    const { callsTo } = renderInsurance('page', {
      [`GET ${registerUrl}`]: (call) => ({ body: registerPage(call.search.get('page') === '2' ? [registerReminded] : [registerMissing], { total: 2, last_page: 2 }) }),
    });
    await findTable();
    await user.click(screen.getByRole('button', { name: 'Exporter' }));
    await waitFor(() => { expect(exported).toHaveLength(1); }, SLOW);
    const text = await (exported[0]?.text() ?? Promise.resolve(''));
    expect(text).toContain('Locataire;Lot;Adresse;Bail;Assureur;Échéance;État');
    expect(text).toContain('Awa Diallo;A12;5 rue Vendôme;BL-2026-0042;MAIF;—;Manquante');
    expect(text).toContain('Marc Chevalier');
    expect(callsTo('GET', registerUrl).some((call) => call.search.get('per_page') === '100' && call.search.get('page') === '2')).toBe(true);
  });

  it('refuse le comptable sans appeler le serveur', async () => {
    const { calls } = renderInsurance('page', registerRoute(), { role: 'accountant' });
    expect(await screen.findByText('Page indisponible pour votre rôle', {}, SLOW)).toBeTruthy();
    expect(calls.filter((call) => call.path === registerUrl)).toHaveLength(0);
  });

  it('affiche l’état vide, l’erreur de chargement et le 403', async () => {
    const empty = renderInsurance('page', registerRoute([]));
    expect(await screen.findByText('Rien à traiter', {}, SLOW)).toBeTruthy();
    empty.unmount();
    const failed = renderInsurance('page', { [`GET ${registerUrl}`]: problem(500, 'server_error') });
    expect(await screen.findByText('Impossible de charger les assurances des locataires', {}, SLOW)).toBeTruthy();
    failed.unmount();
    renderInsurance('page', { [`GET ${registerUrl}`]: problem(403, 'forbidden') });
    expect(await screen.findByText('Impossible de charger les assurances des locataires', {}, SLOW)).toBeTruthy();
  });

  it('lève en mode api quand la source n’est pas montée', () => {
    function Probe() {
      useInsuranceSource();
      return null;
    }
    const render = () => renderTenantRequests(() => <Probe />, {});
    expect(render).toThrow(/Aucune source/);
  });
});

describe('assurances : carte du bail', () => {
  it('affiche la couverture, les dépôts et relance', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderInsurance('card', { [`GET ${overviewUrl}`]: { body: { data: overview } }, [`POST ${reminderUrl}`]: { status: 202, body: { data: { status: 'sent' } } } });
    expect(await screen.findByText('Couverture bientôt échue', {}, SLOW)).toBeTruthy();
    expect(screen.getByText('jusqu’au 15/12/2026')).toBeTruthy();
    const list = await screen.findByRole('list', { name: 'Dépôts d’attestation du bail' });
    expect(await within(list).findByText('Awa Diallo', {}, SLOW)).toBeTruthy();
    await user.click(screen.getByRole('button', { name: 'Relancer les locataires' }));
    const dialog = await screen.findByRole('dialog', { name: 'Relancer les locataires de ce bail ?' });
    await user.click(within(dialog).getByRole('button', { name: 'Envoyer la relance' }));
    await waitFor(() => { expect(callsTo('POST', reminderUrl)).toHaveLength(1); }, SLOW);
  });

  it('ne s’affiche pas et n’appelle rien pour le comptable', async () => {
    const { calls, container } = renderInsurance('card', { [`GET ${overviewUrl}`]: { body: { data: overview } } }, { role: 'accountant' });
    await waitFor(() => { expect(container.textContent).toBe(''); });
    expect(calls.filter((call) => call.path === overviewUrl)).toHaveLength(0);
  });
});
