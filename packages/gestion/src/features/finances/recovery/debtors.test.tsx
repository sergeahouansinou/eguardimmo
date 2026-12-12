import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import * as api from './api/responses.fixtures';
import { locatairesPaths } from '../../locataires/paths';
import { recoveryUrl, renderRecovery, unpaidRoutes } from './testing';
import { UnpaidPage } from './UnpaidPage';

const debtorsPath = recoveryUrl('/debtors');
const kpis = () => screen.getByRole('region', { name: 'Dette par ancienneté' });
const cards = () => within(kpis()).getAllByRole('region').map((card) => norm(card.textContent));
const [heaviest, lightest] = api.debtors.data;
if (!heaviest || !lightest) throw new Error('Fixture des débiteurs incomplète');

const originalCreate = URL.createObjectURL.bind(URL);
const originalRevoke = URL.revokeObjectURL.bind(URL);
afterEach(() => {
  Object.assign(URL, { createObjectURL: originalCreate, revokeObjectURL: originalRevoke });
});

describe('dette par locataire et par ancienneté', () => {
  it('affiche la dette totale et ses trois tranches lues du serveur', async () => {
    const { container, callsTo } = renderRecovery(<UnpaidPage />, unpaidRoutes());

    await screen.findByRole('region', { name: 'Dette par ancienneté' });
    expect(cards()).toEqual([
      'Dette totale2 320 €2 locataires',
      '0 à 30 jours700 €1 créance',
      '31 à 90 jours1 620 €4 créances',
      'Plus de 90 jours0 €aucune créance',
    ]);
    expect(callsTo('GET', debtorsPath)).toHaveLength(1);
    await expectNoA11yViolations(container);
  });

  it('classe les locataires du plus endetté au moins endetté, avec un lien vers leur fiche', async () => {
    renderRecovery(<UnpaidPage />, unpaidRoutes());

    const table = await screen.findByRole('table', { name: 'Dette échue de chaque locataire' });
    const rows = within(table).getAllByRole('row').slice(1).map((row) => norm(row.textContent));
    expect(rows).toEqual([
      `${heaviest.party.name}405/09/202672 jours2 200 €`,
      `${lightest.party.name}115/10/202632 jours120 €`,
    ]);
    expect(within(table).getByRole('link', { name: heaviest.party.name }).getAttribute('href')).toBe(locatairesPaths.detail(heaviest.party.id));
  });

  it('exporte les dettes par locataire en CSV', async () => {
    const createObjectURL = vi.fn<(blob: Blob) => string>(() => 'blob:csv');
    Object.assign(URL, { createObjectURL, revokeObjectURL: vi.fn() });
    renderRecovery(<UnpaidPage />, unpaidRoutes());

    const region = await screen.findByRole('region', { name: 'Dettes par locataire' });
    await userEvent.click(within(region).getByRole('button', { name: 'Exporter' }));

    expect(createObjectURL).toHaveBeenCalledTimes(1);
    const blob = createObjectURL.mock.calls[0]?.[0];
    if (!blob) throw new Error('Aucun fichier exporté');
    const csv = await blob.text();
    const lines = csv.split(/\r?\n/).filter(Boolean).map(norm);
    expect(lines[0]).toContain('Locataire;Créances;Plus ancienne échéance;Retard (jours);Reste dû');
    expect(lines.slice(1)).toEqual([`${heaviest.party.name};4;05/09/2026;72;2 200 €`, `${lightest.party.name};1;15/10/2026;32;120 €`]);
    expect(await screen.findByText('2 locataires exportés dans dettes-locataires.csv.')).toBeTruthy();
  });

  it('sans dette, montre des tranches à zéro et aucune liste par locataire', async () => {
    renderRecovery(<UnpaidPage />, unpaidRoutes(api.debtorsEmpty));

    await screen.findByRole('region', { name: 'Dette par ancienneté' });
    expect(cards()[0]).toBe('Dette totale0 €aucun locataire');
    expect(screen.queryByRole('region', { name: 'Dettes par locataire' })).toBeNull();
  });

  it('signale l’échec de la lecture des dettes sans masquer la liste des créances', async () => {
    renderRecovery(<UnpaidPage />, { ...unpaidRoutes(), [`GET ${debtorsPath}`]: { status: 500, body: { detail: 'panne' } } });

    expect(await screen.findByRole('table', { name: 'Créances impayées' })).toBeTruthy();
    await waitFor(() => { expect(screen.getAllByRole('alert').length).toBeGreaterThan(0); });
    expect(screen.queryByRole('region', { name: 'Dette par ancienneté' })).toBeNull();
  });
});

const selectionBar = () => screen.queryAllByRole('status').find((element) => norm(element.textContent).includes('Total sélectionné')) ?? null;

describe('total de la sélection', () => {
  it('additionne le reste dû des créances cochées sur une seule ligne et se vide sur demande', async () => {
    renderRecovery(<UnpaidPage />, unpaidRoutes());
    await screen.findByRole('table', { name: 'Créances impayées' });
    expect(selectionBar()).toBeNull();

    await userEvent.click(screen.getByRole('checkbox', { name: /Sélectionner l’échéance de Septembre 2026/ }));
    await userEvent.click(screen.getByRole('checkbox', { name: /Sélectionner l’échéance de Octobre 2026/ }));

    const bar = selectionBar();
    if (!bar) throw new Error('Barre de sélection absente');
    expect(norm(bar.textContent)).toBe('2 créances sélectionnées · Total sélectionné : 1 150 €Désélectionner');
    expect(bar.className).toContain('flex-nowrap');
    expect(within(bar).getByText('1 150 €').className).toContain('shrink-0');

    await userEvent.click(within(bar).getByRole('button', { name: 'Désélectionner' }));
    expect(selectionBar()).toBeNull();
    expect(screen.getAllByRole<HTMLInputElement>('checkbox').every((box) => !box.checked)).toBe(true);
  });
});
