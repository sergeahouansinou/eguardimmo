import { fireEvent, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { AgedBalancePage } from './AgedBalancePage';
import { agedBalance, agedBalanceEmpty } from './api/agedBalance.fixtures';
import { reminderBody } from './api/debts.fixtures';
import type { MockRoute } from './api/testing';
import { recoveryUrl, renderRecovery, unpaidRoutes } from './testing';
import { UnpaidPage } from './UnpaidPage';

const path = recoveryUrl('/aged-balance');
const routes = (body: unknown = agedBalance) => ({ [`GET ${path}`]: { body } });

const ROLAND = {
  name: 'Roland Maillot',
  id: '01a26941-e0f1-7143-aadb-0d0870ba1eea',
  lease: 'BL-2026-18244',
  where: 'LOT-80799 · Résidence Moreno',
  property: 'Résidence Moreno',
  propertyId: '01a26941-e0f0-7052-b099-cf099b9895b2',
  mandant: 'Lucas Perrot',
  mandantId: '01a26941-e176-7027-ba53-1f9db60904d2',
  caseId: '01a26941-e1ab-73ea-a364-ec338c111d86',
};
const PHILIPPE = {
  name: 'Philippe Bernard',
  id: '01a26941-e1b4-7067-9c91-6cdc32a9abfc',
  lease: 'BL-2026-55974',
  where: 'LOT-94362 · Résidence Meunier',
  property: 'Résidence Meunier',
  propertyId: '01a26941-e1b3-71af-b4de-7158a1e4b681',
};

const kpis = () => within(screen.getByRole('region', { name: 'Dette par ancienneté' })).getAllByRole('button').map((card) => norm(card.textContent));
const table = () => screen.getByRole('table', { name: 'Balance âgée des locataires' });
const bodyRows = () => within(table()).getAllByRole('row').slice(1).map((row) => norm(row.textContent));
const totalRow = () => bodyRows().at(-1);
const names = () => within(table()).queryAllByRole('link').filter((link) => link.getAttribute('href')?.endsWith('?onglet=compte')).map((link) => link.textContent);

const originalCreate = URL.createObjectURL.bind(URL);
const originalRevoke = URL.revokeObjectURL.bind(URL);
afterEach(() => {
  Object.assign(URL, { createObjectURL: originalCreate, revokeObjectURL: originalRevoke });
});

async function show(body?: unknown, extra: Record<string, MockRoute> = {}) {
  const view = renderRecovery(<AgedBalancePage />, { ...routes(body), ...extra });
  await screen.findByRole('region', { name: 'Dette par ancienneté' });
  return view;
}

const captureCsv = () => {
  const createObjectURL = vi.fn<(blob: Blob) => string>(() => 'blob:csv');
  Object.assign(URL, { createObjectURL, revokeObjectURL: vi.fn() });
  return async () => {
    const blob = createObjectURL.mock.calls[0]?.[0];
    if (!blob) throw new Error('Aucun fichier exporté');
    return (await blob.text()).split(/\r?\n/).filter(Boolean).map(norm);
  };
};

const choose = async (filter: RegExp, option: string) => {
  await userEvent.click(screen.getByRole('button', { name: filter }));
  await userEvent.click(await screen.findByRole('checkbox', { name: option }));
  await userEvent.keyboard('{Escape}');
};

const typeMinimum = async (text: string) => {
  await userEvent.click(screen.getByRole('button', { name: /^Montant minimum/ }));
  const field = await screen.findByPlaceholderText('Ex. 500');
  await userEvent.clear(field);
  await userEvent.type(field, text);
  await userEvent.keyboard('{Escape}');
};

describe('balance âgée des locataires', () => {
  it('répartit la dette par ancienneté avec la part de chaque tranche', async () => {
    const { container, callsTo } = await show();

    expect(kpis()).toEqual([
      'Dette totale2 140 €2 locataires',
      '0 à 30 jours700 €33 % de la dette',
      '31 à 90 jours1 440 €67 % de la dette',
      'Plus de 90 jours0 €—',
    ]);
    expect(callsTo('GET', path)).toHaveLength(1);
    expect(callsTo('GET', path)[0]?.search.has('as_of')).toBe(false);
    expect(norm(screen.getByRole('heading', { level: 1 }).textContent)).toContain('Balance âgée des locataires2');
    expect(screen.getByText(/au 16\/11\/2026/)).toBeTruthy();
    await expectNoA11yViolations(container);
  });

  it('liste chaque bail avec son lot, son non échu, son dernier paiement et son suivi, la plus forte dette d’abord', async () => {
    await show();

    expect(bodyRows()).toEqual([
      `Sélectionner ${ROLAND.name}, bail ${ROLAND.lease}RM${ROLAND.name}LOT-80799 · ${ROLAND.mandant}2 020 €—700 €820 €500 €—10/11/2026Suivi en cours`,
      `Sélectionner ${PHILIPPE.name}, bail ${PHILIPPE.lease}PB${PHILIPPE.name}LOT-94362120 €450 €—120 €———Première relance à envoyer`,
      'Total2 140 €450 €700 €940 €500 €0 €',
    ]);
    expect(within(table()).getByRole('link', { name: ROLAND.name }).getAttribute('href')).toBe(`/locataires/${ROLAND.id}?onglet=compte`);
    expect(screen.getByText('Affichage de 1 à 2 sur 2')).toBeTruthy();
  });

  it('regroupe par mandant avec un sous-total, les lignes sans mandant en dernier', async () => {
    await show();

    await userEvent.click(screen.getByRole('tab', { name: /^Par mandant/ }));

    const rows = bodyRows();
    expect(rows[0]).toBe(`${ROLAND.mandant}1 bail`);
    expect(rows[2]).toBe(`Sous-total ${ROLAND.mandant}2 020 €0 €700 €820 €500 €0 €`);
    expect(rows[3]).toBe('Sans mandant1 bail');
    expect(rows[5]).toBe('Sous-total Sans mandant120 €450 €0 €120 €0 €0 €');
    expect(within(table()).getByRole('link', { name: ROLAND.mandant }).getAttribute('href')).toBe(`/mandants/${ROLAND.mandantId}`);
    expect(within(table()).queryByRole('link', { name: 'Sans mandant' })).toBeNull();
    expect(totalRow()).toBe('Total2 140 €450 €700 €940 €500 €0 €');
  });

  it('place « Sans mandant » en dernier même quand c’est le groupe le plus endetté', async () => {
    const [roland, philippe] = agedBalance.data;
    const swapped = { ...agedBalance, data: [{ ...roland, mandant: null }, { ...philippe, mandant: { party_id: ROLAND.mandantId, name: ROLAND.mandant } }] };
    await show(swapped);

    await userEvent.click(screen.getByRole('tab', { name: /^Par mandant/ }));

    expect(bodyRows().filter((row) => row.includes('1 bail'))).toEqual([`${ROLAND.mandant}1 bail`, 'Sans mandant1 bail']);
  });

  it('regroupe par immeuble avec un lien vers la fiche de l’immeuble', async () => {
    await show();

    await userEvent.click(screen.getByRole('tab', { name: /^Par immeuble/ }));

    expect(bodyRows().filter((row) => row.includes('1 bail'))).toEqual([`${ROLAND.property}1 bail`, `${PHILIPPE.property}1 bail`]);
    expect(within(table()).getByRole('link', { name: ROLAND.property }).getAttribute('href')).toBe(`/biens/immeubles/${ROLAND.propertyId}`);
  });

  it('filtre sans tenir compte des accents ni de la casse et recalcule le total', async () => {
    await show();

    await userEvent.type(screen.getByPlaceholderText('Locataire, bien, mandant…'), 'MORENO');

    expect(bodyRows()).toHaveLength(2);
    expect(totalRow()).toBe('Total2 020 €0 €700 €820 €500 €0 €');

    await userEvent.clear(screen.getByPlaceholderText('Locataire, bien, mandant…'));
    await userEvent.type(screen.getByPlaceholderText('Locataire, bien, mandant…'), 'introuvable');
    expect(screen.getByText('Aucune ligne ne correspond aux filtres')).toBeTruthy();
    expect(screen.queryByRole('table', { name: 'Balance âgée des locataires' })).toBeNull();
  });

  it('exporte la balance filtrée en CSV', async () => {
    const csv = captureCsv();
    await show();

    await userEvent.type(screen.getByPlaceholderText('Locataire, bien, mandant…'), 'Bernard');
    await userEvent.click(screen.getByRole('button', { name: 'Exporter la balance' }));

    const lines = await csv();
    expect(lines[0]).toContain('Locataire;Bail;Lot;Immeuble;Mandant;Dette totale;Non échu;0 à 30 j;31 à 60 j;61 à 90 j;Plus de 90 j;Dernier paiement;Suivi;Dossier');
    expect(lines.slice(1)).toEqual([`${PHILIPPE.name};${PHILIPPE.lease};LOT-94362;${PHILIPPE.property};;120 €;450 €;0 €;120 €;0 €;0 €;—;Première relance à envoyer;`]);
    expect(await screen.findByText('1 ligne dans balance-agee-2026-11-16.csv.')).toBeTruthy();
  });

  it('demande la situation à la date d’arrêté choisie et ferme alors la relance', async () => {
    const { callsTo } = await show();

    await userEvent.click(screen.getByRole('button', { name: /^Date d’arrêté/ }));
    fireEvent.change(await screen.findByLabelText('Arrêter la balance au'), { target: { value: '2026-10-31' } });

    await waitFor(() => { expect(callsTo('GET', path).at(-1)?.search.get('as_of')).toBe('2026-10-31'); });
    await userEvent.keyboard('{Escape}');
    expect(screen.getByText(/Les relances partent de la situation du jour/)).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Relancer les débiteurs' }).hasAttribute('disabled')).toBe(true);
  });

  it.each([
    ['0 à 30 jours', [ROLAND.name]],
    ['31 à 60 jours', [ROLAND.name, PHILIPPE.name]],
    ['61 à 90 jours', [ROLAND.name]],
  ])('filtre par tranche : %s', async (option, expected) => {
    await show();

    await choose(/^Tranche/, option);

    expect(names()).toEqual(expected);
  });

  it('sans dette dans la tranche choisie, annonce qu’aucune ligne ne correspond', async () => {
    await show();

    await choose(/^Tranche/, 'Plus de 90 jours');

    expect(screen.getByText('Aucune ligne ne correspond aux filtres')).toBeTruthy();
    expect(screen.queryByRole('table', { name: 'Balance âgée des locataires' })).toBeNull();
  });

  it('filtre par mandant, y compris les baux sans mandant, et recalcule le total', async () => {
    await show();

    await choose(/^Mandant/, ROLAND.mandant);
    expect(names()).toEqual([ROLAND.name]);
    expect(totalRow()).toBe('Total2 020 €0 €700 €820 €500 €0 €');

    await choose(/^Mandant/, 'Sans mandant');
    expect(names()).toEqual([PHILIPPE.name]);
    expect(totalRow()).toBe('Total120 €450 €0 €120 €0 €0 €');
  });

  it('filtre par immeuble', async () => {
    await show();

    await choose(/^Immeuble ou adresse/, PHILIPPE.property);

    expect(names()).toEqual([PHILIPPE.name]);
    expect(totalRow()).toBe('Total120 €450 €0 €120 €0 €0 €');
  });

  it('filtre par montant minimum sur la dette totale, borne comprise', async () => {
    await show();

    await typeMinimum('500');
    expect(names()).toEqual([ROLAND.name]);

    await typeMinimum('2020');
    expect(names()).toEqual([ROLAND.name]);

    await typeMinimum('2020,01');
    expect(screen.getByText('Aucune ligne ne correspond aux filtres')).toBeTruthy();
  });

  it('signale un montant minimum invalide sans masquer la balance', async () => {
    await show();

    await userEvent.click(screen.getByRole('button', { name: /^Montant minimum/ }));
    await userEvent.type(await screen.findByPlaceholderText('Ex. 500'), 'abc');

    expect(screen.getByText('Saisissez un montant, ex. 500 ou 450,50')).toBeTruthy();
    await userEvent.keyboard('{Escape}');
    expect(bodyRows()).toHaveLength(3);
  });

  it('combine les filtres et exporte seulement les lignes retenues', async () => {
    const csv = captureCsv();
    await show();

    await choose(/^Tranche/, '31 à 60 jours');
    await typeMinimum('1000');
    await userEvent.click(screen.getByRole('button', { name: 'Exporter la balance' }));

    const lines = await csv();
    expect(lines).toHaveLength(2);
    expect(lines[1]).toContain(ROLAND.name);
  });

  it('propose pour chaque bail sa fiche, son compte et son dossier', async () => {
    const { push } = await show();

    await userEvent.click(screen.getByRole('button', { name: `Plus d’actions sur ${ROLAND.name}, bail ${ROLAND.lease}` }));
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Voir le dossier RC-2026-0001' }));

    expect(push).toHaveBeenCalledWith(`/finances/recouvrement/${ROLAND.caseId}`);
  });

  it('imprime toute la balance, sans filtres ni colonne d’actions', async () => {
    const print = vi.spyOn(window, 'print').mockImplementation(() => undefined);
    const { container } = await show();

    await userEvent.click(screen.getByRole('button', { name: 'Imprimer' }));

    expect(print).toHaveBeenCalledTimes(1);
    const sheet = container.querySelector('[data-print-area]');
    expect(sheet?.contains(table())).toBe(true);
    expect(norm(sheet?.textContent)).toContain('situation arrêtée le 16/11/2026');
    expect(screen.getByRole('columnheader', { name: 'Actions' }).className).toContain('print:hidden');
    expect(screen.getByPlaceholderText('Locataire, bien, mandant…').closest('.print\\:hidden')).not.toBeNull();
    print.mockRestore();
  });

  it('relance les débiteurs après confirmation, sans compter ceux qui n’ont pas d’accès', async () => {
    const remindersPath = recoveryUrl('/reminders');
    const { callsTo } = await show(undefined, { [`POST ${remindersPath}`]: { status: 201, body: reminderBody(['queued', 'no_account']) } });

    await userEvent.click(screen.getByRole('button', { name: 'Relancer les débiteurs' }));
    const dialog = await screen.findByRole('dialog', { name: 'Envoyer une relance ?' });
    expect(norm(dialog.textContent)).toContain('1 destinataire recevra');
    expect(callsTo('POST', remindersPath)).toHaveLength(0);
    await userEvent.click(within(dialog).getByRole('button', { name: 'Envoyer à 1 destinataire' }));

    await screen.findByRole('list', { name: 'Résultat par dossier' });
    expect(callsTo('POST', remindersPath)[0]?.body).toEqual({
      targets: agedBalance.data.map((row) => ({ lease_id: row.lease.id, party_id: row.party.id })),
    });
  });

  it('sans dette, annonce que tout est à jour et désactive l’export', async () => {
    await show(agedBalanceEmpty);

    expect(screen.getByText('Aucune dette échue')).toBeTruthy();
    expect(kpis()[0]).toBe('Dette totale0 €aucun locataire');
    expect(screen.getByRole('button', { name: 'Exporter la balance' }).hasAttribute('disabled')).toBe(true);
    expect(screen.queryByRole('table')).toBeNull();
  });

  it('signale l’échec du chargement au lieu d’afficher une balance vide', async () => {
    renderRecovery(<AgedBalancePage />, { [`GET ${path}`]: { status: 500, body: { detail: 'panne' } } });

    await waitFor(() => { expect(screen.getAllByRole('alert').length).toBeGreaterThan(0); });
    expect(screen.queryByRole('region', { name: 'Dette par ancienneté' })).toBeNull();
    expect(screen.queryByText('Aucune dette échue')).toBeNull();
  });

  it('refuse une réponse dont la forme a changé plutôt que d’afficher une balance fausse', async () => {
    const broken = { ...agedBalance, data: agedBalance.data.map((row) => ({ ...row, buckets: { '0_30': row.buckets['0_30'] } })) };
    renderRecovery(<AgedBalancePage />, routes(broken));

    await waitFor(() => { expect(screen.getAllByRole('alert').length).toBeGreaterThan(0); });
    expect(screen.queryByRole('table')).toBeNull();
  });
});

describe('accès depuis la page des impayés', () => {
  it.each(['manager', 'accountant'] as const)('propose la balance âgée au rôle %s', async (role) => {
    renderRecovery(<UnpaidPage />, unpaidRoutes(), { role });

    expect((await screen.findByRole('link', { name: 'Balance âgée' })).getAttribute('href')).toBe('/finances/impayes/balance-agee');
  });
});
