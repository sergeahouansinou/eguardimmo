import { cleanup, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { problem } from '../../../orgapi/testing';
import type { WriteToTenantTarget } from '../../environment';
import { IDS, unitDetail, vacantRow } from '../api/fixtures';
import { ficheRoutes, renderAgency, url } from '../testing';
import { AgencyUnitFiche } from '../UnitFiche';
import { AgencyUnitSummary } from '../UnitSummary';

afterEach(cleanup);

const text = (element: Element) => element.textContent.replace(/\u00a0|\u202f/g, ' ');
const writeToTenant = vi.fn((target: WriteToTenantTarget) => <button type="button">{target.label}</button>);

const fiche = (id: string = IDS.unitPaid) => (
  <AgencyUnitFiche id={id}>
    <AgencyUnitSummary id={id} />
  </AgencyUnitFiche>
);

async function open(routes = ficheRoutes()) {
  const view = renderAgency(fiche(), routes, { pathname: `/biens/${IDS.unitPaid}`, mandat: { writeToTenant } });
  await screen.findByRole('heading', { level: 1 });
  return view;
}

const region = (name: string) => screen.getByRole('region', { name });

describe('AgencyUnitFiche', () => {
  it('affiche l’en-tête, les états et les actions de la planche', async () => {
    const view = await open();
    expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Apt 12LouéLoyer à jour');
    expect(screen.getByText('T2, 38 m² · 14 rue de la République, 69002 Lyon · Marc Chevalier, mandat M-2025-0142')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Biens sous mandat' }).getAttribute('href')).toBe('/biens');
    expect(screen.getByRole('link', { name: 'Modifier' }).getAttribute('href')).toBe(`/biens/${IDS.unitPaid}/modifier`);
    expect(screen.getByRole('link', { name: 'Enregistrer un paiement' }).getAttribute('href')).toBe(`/finances/encaissements/nouveau?bail=${IDS.leasePaid}`);
    expect(screen.getByRole('button', { name: 'Écrire au locataire' })).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Plus d’actions sur le bien' })).toBeTruthy();
    expect(writeToTenant).toHaveBeenCalledWith(expect.objectContaining({ partyId: IDS.tenantPaid, defaultLeaseId: IDS.leasePaid }));
    expect(view.calls.every((call) => call.method === 'GET')).toBe(true);
  });

  it('montre la mosaïque et la galerie de photos', async () => {
    const user = userEvent.setup();
    await open();
    const mosaic = region('Photos du bien');
    expect(await within(mosaic).findByRole('button', { name: 'Voir la photo : Séjour' })).toBeTruthy();
    expect(within(mosaic).getByRole('img', { name: 'Cuisine' }).getAttribute('src')).toContain(`/units/${IDS.unitPaid}/photos/${IDS.photo2}/file`);
    await user.click(within(mosaic).getByRole('button', { name: 'Ajouter' }));
    expect(await screen.findByRole('dialog', { name: 'Ajouter des photos' })).toBeTruthy();
  });

  it('affiche les onglets avec leurs compteurs, historique compris', async () => {
    await open();
    await screen.findByRole('tab', { name: 'Historique' });
    expect(screen.getAllByRole('tab').map((tab) => tab.textContent)).toEqual(['Résumé', 'Encaissements26', 'Documents6', 'Interventions2', 'Historique']);
  });

  it('affiche les quatre indicateurs du résumé', async () => {
    const view = await open();
    const content = text(view.container);
    for (const expected of ['Loyer charges comprises', '700 €', '640 € de loyer et 60 € de provisions', 'Encaissé en novembre', 'Payé le 03/11/2026', 'Honoraires du mandat', '7 %', 'TTC, sur loyer et charges', 'Dépôt de garantie', '640 €', 'Conforme au bail']) {
      expect(content).toContain(expected);
    }
  });

  it('remplit les caractéristiques et l’occupation', async () => {
    await open();
    const facts = region('Caractéristiques');
    await waitFor(() => { expect(text(facts)).toContain('C, valable jusqu’au 10/01/2036'); });
    await waitFor(() => { expect(text(facts)).toContain('Cabinet Lefèvre'); });
    for (const expected of ['T2, 38 m²', '3e sur 5, ascenseur', '14 rue de la République, 69002 Lyon', 'Marc Chevalier', 'M-2025-0142', 'Individuel, gaz']) expect(text(facts)).toContain(expected);
    const occupation = region('Occupation');
    for (const expected of ['Thomas Girard', 'Locataire · bail B-2024-018', 'Bail du 01/09/2024 au 31/08/2027', 'Vide · 640 € + 60 € de provisions']) expect(text(occupation)).toContain(expected);
    expect(within(occupation).getByRole('link', { name: 'Ouvrir la fiche de Thomas Girard' }).getAttribute('href')).toBe(`/locataires/${IDS.tenantPaid}`);
  });

  it('liste les derniers encaissements et les interventions, puis ouvre l’onglet', async () => {
    const user = userEvent.setup();
    const view = await open();
    const payments = region('Derniers encaissements');
    const table = await within(payments).findByRole('table');
    expect(within(table).getAllByRole('columnheader').map((cell) => cell.textContent)).toEqual(['Date', 'Libellé', 'Mode', 'Montant']);
    await waitFor(() => { expect(text(table)).toContain('Échéance de novembre'); });
    for (const expected of ['03/11/2026', 'Virement', '700,00 €']) expect(text(table)).toContain(expected);
    expect(view.calls.find((call) => call.path === url('/rent/payments'))?.search.get('lease')).toBe(IDS.leasePaid);
    expect(view.calls.find((call) => call.path === url('/interventions'))?.search.get('unit_id')).toBe(IDS.unitPaid);

    await user.click(within(payments).getByRole('button', { name: 'Tout voir : 26 encaissements' }));
    expect(screen.getByRole('tab', { name: /^Encaissements/ }).getAttribute('aria-selected')).toBe('true');
  });

  it('charge les documents du bien dans leur onglet', async () => {
    const user = userEvent.setup();
    const view = await open();
    await user.click(screen.getByRole('tab', { name: /^Documents/ }));
    await waitFor(() => { expect(screen.getAllByRole('button', { name: /^Télécharger / }).length).toBeGreaterThan(0); });
    const search = view.calls.find((call) => call.path === url('/documents/library'))?.search;
    expect(search?.get('subject_type')).toBe('unit');
    expect(search?.get('subject_id')).toBe(IDS.unitPaid);
  });

  it('dit « non vérifiable » quand le DPE ou le syndic ne répond pas', async () => {
    await open({
      ...ficheRoutes(),
      [`GET ${url('/documents/certificates')}`]: problem(403, 'subscription_required'),
      [`GET ${url(`/properties/${IDS.property}/contacts`)}`]: problem(500, 'server_error'),
    });
    await waitFor(() => { expect(text(region('Caractéristiques')).match(/Non vérifiable/g)).toHaveLength(2); });
  });

  it('présente un bien vacant sans paiement ni locataire', async () => {
    const body = unitDetail(vacantRow, { deposit_held: null, counts: { payments: 0, documents: 0, interventions: 0 } });
    const view = renderAgency(fiche(IDS.unitVacant), ficheRoutes(IDS.unitVacant, body), { pathname: `/biens/${IDS.unitVacant}`, mandat: { writeToTenant } });
    expect((await screen.findByRole('heading', { level: 1 })).textContent).toBe('Studio 2Vacant');
    expect(screen.queryByRole('link', { name: 'Enregistrer un paiement' })).toBeNull();
    expect(screen.getByText('Bien vacant : aucun bail en cours.')).toBeTruthy();
    expect(text(view.container)).toContain('sans mandat en cours');
    expect(view.calls.some((call) => call.path === url('/rent/payments'))).toBe(false);
  });

  it('distingue bien introuvable et panne', async () => {
    renderAgency(fiche(), { [`GET ${url(`/reporting/portfolio/${IDS.unitPaid}`)}`]: problem(404, 'unit_not_found') });
    expect(await screen.findByText('Bien introuvable')).toBeTruthy();
    cleanup();

    renderAgency(fiche(), { [`GET ${url(`/reporting/portfolio/${IDS.unitPaid}`)}`]: problem(500, 'server_error') });
    expect(await screen.findByText('La fiche du bien n’a pas pu être chargée')).toBeTruthy();
  });
});
