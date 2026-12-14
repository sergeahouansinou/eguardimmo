import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { DEBT_IDS, debtsBody, debtsEmpty, reminderBody } from './api/debts.fixtures';
import type { MockRoute, RecordedCall } from './api/testing';
import { DebtsPage } from './DebtsPage';
import { recoveryUrl, renderRecovery } from './testing';
import type { RecoveryRole } from './permissions';

const debtsPath = recoveryUrl('/debts');
const remindersPath = recoveryUrl('/reminders');

const originalCreate = URL.createObjectURL.bind(URL);
const originalRevoke = URL.revokeObjectURL.bind(URL);
afterEach(() => {
  Object.assign(URL, { createObjectURL: originalCreate, revokeObjectURL: originalRevoke });
});

async function show(extra: Record<string, MockRoute> = {}, options: { role?: RecoveryRole } = {}) {
  const view = renderRecovery(<DebtsPage />, { [`GET ${debtsPath}`]: { body: debtsBody }, ...extra }, options);
  await screen.findByRole('table', { name: 'Dettes des locataires' });
  return view;
}

const table = () => screen.getByRole('table', { name: 'Dettes des locataires' });
const bodyRows = () => within(table()).getAllByRole('row').slice(1).map((row) => norm(row.textContent));
const lastSearch = (calls: RecordedCall[]) => Object.fromEntries(calls.at(-1)?.search ?? []);

describe('impayés et dettes de l’agence', () => {
  it('affiche la synthèse, la frise d’ancienneté, les vues et le tableau tels que l’API les sert', async () => {
    const { container, callsTo } = await show();

    expect(lastSearch(callsTo('GET', debtsPath))).toEqual({ tab: 'current', sort: 'days_overdue', direction: 'desc', page: '1', per_page: '25' });
    expect(screen.getByRole('heading', { level: 1 }).textContent).toContain('Impayés et dettes');
    const summary = norm(screen.getByRole('region', { name: 'Synthèse de la dette' }).textContent);
    expect(summary).toContain('Dette totale');
    expect(summary).toContain('960 €');
    expect(summary).toContain('2 locataires, 1 mandant');
    expect(summary).toContain('aucun dossier');
    const frieze = norm(screen.getByRole('region', { name: 'Ancienneté de la dette' }).textContent);
    expect(frieze).toContain('au 16/11/2026');
    expect(frieze).toContain('10 à 19 jours · 960 €');
    expect(frieze).not.toContain('Moins de 10 jours');
    for (const name of [/^Dettes en cours ?2$/, /^Plans d’apurement ?0$/, /^Procédures ?1$/, /^Soldées ?4$/]) expect(screen.getByRole('tab', { name })).toBeTruthy();
    expect(bodyRows()).toEqual([
      'Sélectionner Louis Petit, APT-7LPLouis PetitBail BL-2026-0007APT-7Famille Bernard01/11/2026510 €15 jours08/11/2026Mise en demeure à envoyer',
      'Sélectionner Anaïs Roux, BL-2026-0014ARAnaïs RouxBail BL-2026-0014——04/11/2026450 €12 jours—Première relance à envoyer',
      'Total960 €',
    ]);
    expect(within(table()).getByRole('link', { name: 'Louis Petit' }).getAttribute('href')).toBe(`/finances/impayes/${DEBT_IDS.louisLease}?locataire=${DEBT_IDS.louis}`);
    expect(screen.getByRole('link', { name: 'Balance âgée' }).getAttribute('href')).toBe('/finances/impayes/balance-agee');
    expect(screen.getByRole('link', { name: 'Dossiers de recouvrement' }).getAttribute('href')).toBe('/finances/recouvrement');
    expect(screen.getByText('Affichage de 1 à 2 sur 2')).toBeTruthy();
    expect(callsTo('POST', remindersPath)).toHaveLength(0);
    await expectNoA11yViolations(container);
  });

  it('transmet au serveur la tranche, la recherche, la vue et le tri', async () => {
    const { callsTo } = await show();
    const calls = () => callsTo('GET', debtsPath);

    await userEvent.click(within(screen.getByRole('region', { name: 'Synthèse de la dette' })).getByRole('button', { name: /31 à 90 jours/ }));
    await waitFor(() => { expect(lastSearch(calls())).toMatchObject({ age_min: '31', age_max: '90' }); });

    await userEvent.type(screen.getByPlaceholderText('Locataire, bien, mandant…'), 'Petit');
    await waitFor(() => { expect(lastSearch(calls())).toMatchObject({ q: 'Petit', in: 'all' }); });
    expect(calls().filter((call) => call.search.get('q') === 'P')).toHaveLength(0);

    await userEvent.click(within(table()).getByRole('button', { name: /Reste dû/ }));
    await waitFor(() => { expect(lastSearch(calls())).toMatchObject({ sort: 'outstanding', direction: 'desc' }); });

    await userEvent.click(screen.getByRole('tab', { name: /^Soldées/ }));
    await waitFor(() => { expect(lastSearch(calls())).toMatchObject({ tab: 'settled' }); });
  });

  it('dit qu’il n’y a aucune dette sans inventer de ligne', async () => {
    renderRecovery(<DebtsPage />, { [`GET ${debtsPath}`]: { body: debtsEmpty } });

    expect(await screen.findByText('Aucune dette en cours')).toBeTruthy();
    expect(screen.queryByRole('table')).toBeNull();
    expect(screen.getByRole('button', { name: 'Exporter' }).hasAttribute('disabled')).toBe(true);
  });

  it.each([
    ['une panne', { status: 500, body: { detail: 'panne' } }],
    ['une réponse dont la forme a changé', { body: { ...debtsBody, data: [{ outstanding: 1 }] } }],
  ])('signale %s au lieu d’une liste vide', async (_label, reply) => {
    renderRecovery(<DebtsPage />, { [`GET ${debtsPath}`]: reply });

    await waitFor(() => { expect(screen.getAllByRole('alert').length).toBeGreaterThan(0); });
    expect(screen.queryByRole('table')).toBeNull();
    expect(screen.queryByText('Aucune dette en cours')).toBeNull();
  });

  it('exporte toutes les lignes filtrées en CSV', async () => {
    const createObjectURL = vi.fn<(blob: Blob) => string>(() => 'blob:csv');
    Object.assign(URL, { createObjectURL, revokeObjectURL: vi.fn() });
    const { callsTo } = await show();

    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));

    await waitFor(() => { expect(createObjectURL).toHaveBeenCalledTimes(1); });
    expect(lastSearch(callsTo('GET', debtsPath))).toMatchObject({ per_page: '100', page: '1' });
    const blob = createObjectURL.mock.calls[0]?.[0];
    if (!blob) throw new Error('Aucun fichier exporté');
    const lines = (await blob.text()).split(/\r?\n/).filter(Boolean).map(norm);
    expect(lines).toHaveLength(3);
    expect(lines[1]).toContain('Louis Petit;BL-2026-0007;APT-7;Résidence Vendôme;Famille Bernard;01/11/2026;510 €;15;08/11/2026;Mise en demeure à envoyer');
  });
});

describe('relance d’une sélection', () => {
  const selectAll = () => userEvent.click(within(table()).getByRole('checkbox', { name: /Tout sélectionner/ }));

  it('demande confirmation avec le nombre de destinataires, envoie avec une clé d’idempotence et détaille chaque cible', async () => {
    const { callsTo } = await show({ [`POST ${remindersPath}`]: { status: 201, body: reminderBody(['queued', 'no_account']) } });

    expect(screen.getByRole('button', { name: 'Relancer la sélection' }).hasAttribute('disabled')).toBe(true);
    await selectAll();
    await userEvent.click(screen.getByRole('button', { name: 'Relancer la sélection' }));

    const dialog = await screen.findByRole('dialog', { name: 'Envoyer une relance ?' });
    expect(norm(dialog.textContent)).toContain('1 destinataire recevra une notification « Rappel de loyer »');
    expect(norm(dialog.textContent)).toContain('1 dossier sans espace locataire : aucun message ne partira.');
    expect(callsTo('POST', remindersPath)).toHaveLength(0);

    await userEvent.click(within(dialog).getByRole('button', { name: 'Envoyer à 1 destinataire' }));

    const results = await screen.findByRole('list', { name: 'Résultat par dossier' });
    expect(within(results).getAllByRole('listitem').map((item) => norm(item.textContent))).toEqual([
      'Louis Petit · bail BL-2026-0007Confiée à la notification',
      'Anaïs Roux · bail BL-2026-0014Sans compte : rien envoyé',
    ]);
    const [call] = callsTo('POST', remindersPath);
    expect(call?.headers.get('Idempotency-Key')).toMatch(/^[A-Za-z0-9._:-]{8,64}$/);
    expect(call?.body).toEqual({
      targets: [
        { lease_id: DEBT_IDS.louisLease, party_id: DEBT_IDS.louis },
        { lease_id: DEBT_IDS.anaisLease, party_id: DEBT_IDS.anais },
      ],
    });
    expect(callsTo('POST', remindersPath)).toHaveLength(1);
  });

  it.each([
    ['le débit dépassé', 429, 'too_many_requests'],
    ['une panne du serveur', 500, 'server_error'],
  ])('après %s, garde la même clé au réessai', async (_label, status, code) => {
    let attempts = 0;
    const { callsTo } = await show({
      [`POST ${remindersPath}`]: () => {
        attempts += 1;
        return attempts === 1 ? { status, body: { status, code, detail: 'refus' } } : { status: 201, body: reminderBody(['queued', 'no_account']) };
      },
    });
    await selectAll();
    await userEvent.click(screen.getByRole('button', { name: 'Relancer la sélection' }));
    await userEvent.click(await screen.findByRole('button', { name: 'Envoyer à 1 destinataire' }));

    expect(await screen.findByText('Envoi non confirmé')).toBeTruthy();
    expect(screen.queryByRole('list', { name: 'Résultat par dossier' })).toBeNull();
    await userEvent.click(screen.getByRole('button', { name: 'Réessayer l’envoi' }));

    await screen.findByRole('list', { name: 'Résultat par dossier' });
    const keys = callsTo('POST', remindersPath).map((call) => call.headers.get('Idempotency-Key'));
    expect(keys).toHaveLength(2);
    expect(keys[1]).toBe(keys[0]);
  });

  it('change de clé quand le serveur la dit déjà utilisée pour une autre sélection', async () => {
    const { callsTo } = await show({ [`POST ${remindersPath}`]: { status: 409, body: { status: 409, code: 'recovery_idempotency_key_reused' } } });
    await selectAll();
    await userEvent.click(screen.getByRole('button', { name: 'Relancer la sélection' }));
    await userEvent.click(await screen.findByRole('button', { name: 'Envoyer à 1 destinataire' }));
    expect(await screen.findByText(/La sélection a changé depuis le premier essai/)).toBeTruthy();

    await userEvent.click(screen.getByRole('button', { name: 'Réessayer l’envoi' }));

    await waitFor(() => { expect(callsTo('POST', remindersPath)).toHaveLength(2); });
    const [first, second] = callsTo('POST', remindersPath).map((call) => call.headers.get('Idempotency-Key'));
    expect(second).not.toBe(first);
  });

  it('n’envoie rien quand on annule', async () => {
    const { callsTo } = await show();
    await selectAll();
    await userEvent.click(screen.getByRole('button', { name: 'Relancer la sélection' }));

    await userEvent.click(within(await screen.findByRole('dialog')).getByRole('button', { name: 'Annuler' }));

    expect(screen.queryByRole('dialog')).toBeNull();
    expect(callsTo('POST', remindersPath)).toHaveLength(0);
  });

  it('bloque l’envoi quand personne ne peut recevoir la relance', async () => {
    await show();
    await userEvent.click(screen.getByRole('checkbox', { name: 'Sélectionner Anaïs Roux, BL-2026-0014' }));
    await userEvent.click(screen.getByRole('button', { name: 'Relancer la sélection' }));

    const dialog = await screen.findByRole('dialog');
    expect(norm(dialog.textContent)).toContain('Aucun destinataire ne peut être relancé');
    expect(within(dialog).getByRole('button', { name: 'Envoyer à 0 destinataire' }).hasAttribute('disabled')).toBe(true);
  });

  it('ne propose aucune relance au comptable', async () => {
    await show({}, { role: 'accountant' });
    await selectAll();

    expect(screen.queryByRole('button', { name: 'Relancer la sélection' })).toBeNull();
    expect(screen.queryByRole('button', { name: 'Envoyer une relance' })).toBeNull();
    expect(screen.getByRole('button', { name: 'Exporter la sélection' })).toBeTruthy();
  });
});
