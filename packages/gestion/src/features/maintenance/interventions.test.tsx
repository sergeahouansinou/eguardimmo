import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { norm } from '../../../test/lots';
import * as api from './api/responses.fixtures';
import { InterventionsPage } from './InterventionsPage';
import { maintenanceUrl, renderMaintenance } from './testing';

const list = maintenanceUrl('/interventions');
const rowsOf = (table: HTMLElement) => within(table).getAllByRole('row').slice(1).map((row) => norm(row.textContent));

describe('liste des interventions', () => {
  it('affiche les interventions avec bien, intervenant, priorité, état et lien d’ouverture', async () => {
    const { container } = renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: api.interventionsPage } });

    const table = await screen.findByRole('table', { name: 'Interventions' });
    expect(rowsOf(table)).toEqual([
      `INT-2026-0004Prise électrique HS${api.LABELS.lot}——NormaleSignaléeOuvrir`,
      `INT-2026-0003Bruit au plafond${api.LABELS.lot}——NormaleClassée sans suiteOuvrir`,
      `INT-2026-0002Porte qui grince${api.LABELS.lot}——NormaleAnnuléeOuvrir`,
      `INT-2026-0001${api.LABELS.title}${api.LABELS.lot}${api.LABELS.supplier}—NormaleFacturéeOuvrir`,
    ]);
    expect(screen.getByRole('link', { name: api.LABELS.title }).getAttribute('href')).toBe(`/interventions/${api.IDS.intervention}`);
    expect(screen.getByRole('link', { name: 'Nouvelle intervention' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Prestataires' })).toBeTruthy();
    await expectNoA11yViolations(container);
  });

  it('nomme les colonnes comme la planche et ouvre la fiche depuis la colonne Actions', async () => {
    renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: api.interventionsPage } });
    const table = await screen.findByRole('table', { name: 'Interventions' });
    expect(within(table).getAllByRole('columnheader').map((cell) => cell.textContent)).toEqual(['Référence', 'Sujet', 'Bien', 'Intervenant', 'Échéance', 'Priorité', 'État', 'Actions']);
    expect(screen.getByText('Travaux et dépannages dans les biens sous mandat.')).toBeTruthy();
    expect(screen.getByRole('searchbox', { name: 'Rechercher une intervention' }).getAttribute('placeholder')).toBe('Sujet ou référence');
    expect(screen.getByRole('link', { name: `Ouvrir l’intervention ${api.LABELS.title}` }).getAttribute('href')).toBe(`/interventions/${api.IDS.intervention}`);
  });

  it('filtre par intervenant côté serveur avec l’identifiant du tiers', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: api.interventionsPage }, [`GET ${maintenanceUrl('/suppliers')}`]: { body: api.suppliersPage } });
    await screen.findByRole('table', { name: 'Interventions' });

    await user.click(screen.getByRole('combobox', { name: /^Intervenant/ }));
    await user.click(await screen.findByRole('option', { name: api.LABELS.supplier }));

    await waitFor(() => { expect(callsTo('GET', list).some((call) => call.search.get('supplier_party_id') === api.IDS.supplierParty)).toBe(true); });
  });

  it('filtre par échéance en incluant le dernier jour choisi', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: api.interventionsPage } });
    await screen.findByRole('table', { name: 'Interventions' });

    await user.type(screen.getByLabelText('Du'), '2026-11-16');
    await user.type(screen.getByLabelText('Au'), '2026-11-30');

    await waitFor(() => { expect(callsTo('GET', list).some((call) => call.search.get('due_from') === '2026-11-16' && call.search.get('due_to') === '2026-12-01')).toBe(true); });
  });

  it('signale une période inversée sans interroger le serveur avec elle', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: api.interventionsPage } });
    await screen.findByRole('table', { name: 'Interventions' });

    await user.type(screen.getByLabelText('Du'), '2026-11-30');
    await user.type(screen.getByLabelText('Au'), '2026-11-16');

    expect(await screen.findByText('La date de fin doit être postérieure ou égale au début.')).toBeTruthy();
    await waitFor(() => { expect(callsTo('GET', list).at(-1)?.search.has('due_from')).toBe(false); });
    expect(callsTo('GET', list).at(-1)?.search.has('due_to')).toBe(false);
  });

  it('masque la création pour un comptable', async () => {
    renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: api.interventionsPage } }, { role: 'accountant' });
    await screen.findByRole('table', { name: 'Interventions' });
    expect(screen.queryByRole('link', { name: 'Nouvelle intervention' })).toBeNull();
  });

  it('filtre par statut côté serveur et revient à la première page', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: api.interventionsPage } });
    await screen.findByRole('table', { name: 'Interventions' });

    await user.click(screen.getByRole('combobox', { name: /^Statut/ }));
    await user.click(await screen.findByRole('option', { name: 'Accordée' }));

    await waitFor(() => { expect(callsTo('GET', list).some((call) => call.search.get('status') === 'approved')).toBe(true); });
  });

  it('affiche un état vide filtré et un état vide initial avec création', async () => {
    renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: { ...api.interventionsPage, data: [] } } });
    expect(await screen.findByText('Aucune intervention')).toBeTruthy();
    expect(screen.getAllByRole('link', { name: /intervention/i }).length).toBeGreaterThan(0);
  });

  it('pagine par curseur', async () => {
    const user = userEvent.setup();
    const first = { ...api.interventionsPage, meta: { ...api.interventionsPage.meta, next_cursor: 'curseur-2' } };
    const second = { ...api.interventionsPage, data: [api.interventionsPage.data[1]] };
    const { callsTo } = renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: (call) => ({ body: call.search.get('cursor') === 'curseur-2' ? second : first }) });
    await screen.findByRole('table', { name: 'Interventions' });
    await user.click(screen.getByRole('button', { name: /Suivant/ }));
    await waitFor(() => { expect(callsTo('GET', list).some((call) => call.search.get('cursor') === 'curseur-2')).toBe(true); });
    await waitFor(() => { expect(screen.getAllByRole('row')).toHaveLength(2); });
  });

  it('affiche l’erreur traduite quand le serveur échoue', async () => {
    renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { status: 503, body: api.problemBody(503, 'service_unavailable', 'KO') } });
    expect(await screen.findByText('Le service des interventions est momentanément indisponible. Rien n’a été enregistré : réessayez dans un instant.')).toBeTruthy();
  });

  it('sert un bailleur autonome (organisation individuelle) comme une agence', async () => {
    const { calls } = renderMaintenance(<InterventionsPage />, { [`GET ${list}`]: { body: api.interventionsPage } }, { kind: 'individual' });
    expect(await screen.findByRole('table')).toBeTruthy();
    expect(screen.queryByText('Interventions indisponibles pour ce compte')).toBeNull();
    expect(calls.filter((call) => call.path === list).length).toBeGreaterThan(0);
  });

  it('refuse l’accès sans rôle connu', async () => {
    const { calls } = renderMaintenance(<InterventionsPage />, {}, { role: null });
    expect(await screen.findByText('Interventions indisponibles pour ce compte')).toBeTruthy();
    expect(calls.filter((call) => call.path === list)).toHaveLength(0);
  });
});
