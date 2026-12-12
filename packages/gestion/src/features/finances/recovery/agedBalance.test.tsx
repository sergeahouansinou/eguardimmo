import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { AgedBalancePage } from './AgedBalancePage';
import { agedBalance, agedBalanceEmpty } from './api/agedBalance.fixtures';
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

const kpis = () => within(screen.getByRole('region', { name: 'Dette par ancienneté' })).getAllByRole('region').map((card) => norm(card.textContent));
const table = () => screen.getByRole('table', { name: 'Balance âgée des locataires' });
const bodyRows = () => within(table()).getAllByRole('row').slice(1).map((row) => norm(row.textContent));

const originalCreate = URL.createObjectURL.bind(URL);
const originalRevoke = URL.revokeObjectURL.bind(URL);
afterEach(() => {
  Object.assign(URL, { createObjectURL: originalCreate, revokeObjectURL: originalRevoke });
});

async function show(body?: unknown) {
  const view = renderRecovery(<AgedBalancePage />, routes(body));
  await screen.findByRole('region', { name: 'Dette par ancienneté' });
  return view;
}

describe('balance âgée des locataires', () => {
  it('répartit la dette en quatre tranches avec la part de chacune', async () => {
    const { container, callsTo } = await show();

    expect(kpis()).toEqual([
      'Dette totale2 140 €2 locataires',
      '0 à 30 jours700 €33 % de la dette',
      '31 à 60 jours940 €44 % de la dette',
      '61 à 90 jours500 €23 % de la dette',
      'Plus de 90 jours0 €—',
    ]);
    expect(callsTo('GET', path)).toHaveLength(1);
    expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Balance âgée des locataires');
    expect(screen.getByText(/au 16\/11\/2026/)).toBeTruthy();
    await expectNoA11yViolations(container);
  });

  it('liste chaque bail avec son lot, son mandant, son dernier paiement et son suivi, la plus forte dette d’abord', async () => {
    await show();

    expect(bodyRows()).toEqual([
      `${ROLAND.name}Bail ${ROLAND.lease} · ${ROLAND.where} · Mandant : ${ROLAND.mandant}2 020 €700 €820 €500 €—10/11/2026RC-2026-0001 · OuvertAppel téléphonique le 16/11/2026`,
      `${PHILIPPE.name}Bail ${PHILIPPE.lease} · ${PHILIPPE.where}120 €—120 €———Aucun dossier`,
      'Total2 140 €700 €940 €500 €0 €',
    ]);
    const links = within(table()).getAllByRole('link');
    expect(links.map((link) => link.getAttribute('href'))).toEqual([`/locataires/${ROLAND.id}`, `/finances/recouvrement/${ROLAND.caseId}`, `/locataires/${PHILIPPE.id}`]);
  });

  it('regroupe par mandant avec un sous-total, les lignes sans mandant en dernier', async () => {
    await show();

    await userEvent.click(screen.getByRole('radio', { name: 'Par mandant' }));

    const rows = bodyRows();
    expect(rows[0]).toBe(`${ROLAND.mandant}1 bail`);
    expect(rows[2]).toBe(`Sous-total ${ROLAND.mandant}2 020 €700 €820 €500 €0 €`);
    expect(rows[3]).toBe('Sans mandant1 bail');
    expect(rows[5]).toBe('Sous-total Sans mandant120 €0 €120 €0 €0 €');
    expect(within(table()).getByRole('link', { name: ROLAND.mandant }).getAttribute('href')).toBe(`/mandants/${ROLAND.mandantId}`);
    expect(within(table()).queryByRole('link', { name: 'Sans mandant' })).toBeNull();
    expect(rows.at(-1)).toBe('Total2 140 €700 €940 €500 €0 €');
  });

  it('place « Sans mandant » en dernier même quand c’est le groupe le plus endetté', async () => {
    const [roland, philippe] = agedBalance.data;
    const swapped = { ...agedBalance, data: [{ ...roland, mandant: null }, { ...philippe, mandant: { party_id: ROLAND.mandantId, name: ROLAND.mandant } }] };
    await show(swapped);

    await userEvent.click(screen.getByRole('radio', { name: 'Par mandant' }));

    expect(bodyRows().filter((row) => row.includes('1 bail'))).toEqual([`${ROLAND.mandant}1 bail`, 'Sans mandant1 bail']);
  });

  it('regroupe par immeuble avec un lien vers la fiche de l’immeuble', async () => {
    await show();

    await userEvent.click(screen.getByRole('radio', { name: 'Par immeuble' }));

    expect(bodyRows().filter((row) => row.includes('1 bail'))).toEqual([`${ROLAND.property}1 bail`, `${PHILIPPE.property}1 bail`]);
    expect(within(table()).getByRole('link', { name: ROLAND.property }).getAttribute('href')).toBe(`/biens/immeubles/${ROLAND.propertyId}`);
  });

  it('filtre sans tenir compte des accents ni de la casse et recalcule le total', async () => {
    await show();

    await userEvent.type(screen.getByPlaceholderText('Locataire, bien, mandant…'), 'MORENO');

    expect(bodyRows()).toHaveLength(2);
    expect(bodyRows()[1]).toBe('Total2 020 €700 €820 €500 €0 €');

    await userEvent.clear(screen.getByPlaceholderText('Locataire, bien, mandant…'));
    await userEvent.type(screen.getByPlaceholderText('Locataire, bien, mandant…'), 'introuvable');
    expect(screen.getByText('Aucune ligne ne correspond à « introuvable ».')).toBeTruthy();
    expect(screen.queryByRole('table', { name: 'Balance âgée des locataires' })).toBeNull();
  });

  it('exporte la balance filtrée en CSV', async () => {
    const createObjectURL = vi.fn<(blob: Blob) => string>(() => 'blob:csv');
    Object.assign(URL, { createObjectURL, revokeObjectURL: vi.fn() });
    await show();

    await userEvent.type(screen.getByPlaceholderText('Locataire, bien, mandant…'), 'Bernard');
    await userEvent.click(screen.getByRole('button', { name: 'Exporter la balance' }));

    const blob = createObjectURL.mock.calls[0]?.[0];
    if (!blob) throw new Error('Aucun fichier exporté');
    const lines = (await blob.text()).split(/\r?\n/).filter(Boolean).map(norm);
    expect(lines[0]).toContain('Locataire;Bail;Lot;Immeuble;Mandant;Dette totale;0 à 30 j;31 à 60 j;61 à 90 j;Plus de 90 j;Dernier paiement;Suivi');
    expect(lines.slice(1)).toEqual([`${PHILIPPE.name};${PHILIPPE.lease};LOT-94362;${PHILIPPE.property};;120 €;0 €;120 €;0 €;0 €;—;`]);
    expect(await screen.findByText('1 ligne dans balance-agee-2026-11-16.csv.')).toBeTruthy();
  });

  it('propose de relancer les débiteurs depuis la balance', async () => {
    await show();

    expect(screen.getByRole('link', { name: 'Relancer les débiteurs' }).getAttribute('href')).toBe('/finances/impayes');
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
