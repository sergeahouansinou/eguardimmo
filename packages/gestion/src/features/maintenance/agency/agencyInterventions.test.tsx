import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import type { ReactElement } from 'react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { OrgInfoSourceProvider } from '../../orgapi';
import { orgInfoStub } from '../../orgapi/testing';
import * as api from '../api/responses.fixtures';
import { maintenanceUrl, renderMaintenance } from '../testing';
import { AgencyInterventionDetailPage } from './AgencyInterventionDetailPage';
import { AgencyInterventionFormPage } from './AgencyInterventionFormPage';
import { AgencyInterventionsPage } from './AgencyInterventionsPage';
import { agencyDetail, agencyPage, agencyRow, contextBody } from './testing';

const SLOW = { timeout: 4000 };
const listUrl = maintenanceUrl('/interventions');
const detailUrl = maintenanceUrl(`/interventions/${api.IDS.intervention}`);

const render = (ui: ReactElement, routes: Parameters<typeof renderMaintenance>[1], options: Parameters<typeof renderMaintenance>[2] = {}) =>
  renderMaintenance(<OrgInfoSourceProvider source={orgInfoStub()}>{ui}</OrgInfoSourceProvider>, routes, options);

afterEach(() => { vi.useRealTimers(); });

describe('interventions de l’agence', () => {
  const routes = { [`GET ${listUrl}`]: { body: agencyPage([agencyRow], 3) }, [`GET ${maintenanceUrl('/suppliers')}`]: { body: api.suppliersPage } };

  it('reprend la planche : indicateurs, onglets, colonnes, état du devis et pied', async () => {
    const { calls } = render(<AgencyInterventionsPage />, routes);
    const row = (await screen.findByRole('link', { name: 'Fuite sous l’évier' }, SLOW)).closest('tr') as HTMLElement;

    expect(screen.getByRole('region', { name: 'Interventions ouvertes' }).textContent).toContain('1 urgente');
    expect(screen.getByRole('region', { name: 'Devis à soumettre' }).textContent).toMatch(/380\s€/);
    expect(screen.getByRole('region', { name: 'Terminées en octobre' }).textContent).toContain('délai moyen de 4 jours');
    expect(screen.getAllByRole('tab').map((tab) => tab.textContent)).toEqual(['Ouvertes3', 'Terminées8', 'Archivées0']);
    expect(screen.getAllByRole('columnheader').map((header) => header.textContent)).toEqual(['Sujet', 'Bien', 'Intervenant', 'Échéance', 'Priorité', 'État', 'Actions']);
    expect(within(row).getByText('Marc Chevalier')).toBeTruthy();
    expect(within(row).getByText('Plomberie Sanvi')).toBeTruthy();
    expect(within(row).getByText('Devis à soumettre')).toBeTruthy();
    expect(within(row).getByText('Urgente')).toBeTruthy();
    expect(screen.getByText('Affichage de 1 à 1 sur 3')).toBeTruthy();
    expect(screen.getByRole('link', { name: /Prestataires/ })).toBeTruthy();
    const first = calls.find((call) => call.path === listUrl)?.search;
    expect([first?.get('tab'), first?.get('sort'), first?.get('page'), first?.get('per_page')]).toEqual(['open', 'priority', '1', '25']);
  });

  it('envoie onglet, tri, recherche et priorité au serveur', async () => {
    const { calls } = render(<AgencyInterventionsPage />, routes);
    await screen.findByRole('link', { name: 'Fuite sous l’évier' }, SLOW);
    const last = () => calls.filter((call) => call.path === listUrl).at(-1)?.search;

    await userEvent.click(screen.getByRole('tab', { name: /Terminées/ }));
    await waitFor(() => { expect(last()?.get('tab')).toBe('done'); });
    const header = await screen.findByRole('columnheader', { name: /Échéance/ }, SLOW);
    await userEvent.click(within(header).getByRole('button'));
    await waitFor(() => { expect(last()?.get('sort')).toBe('due'); });
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher une intervention' }), 'fuite');
    await waitFor(() => { expect(last()?.get('search')).toBe('fuite'); }, SLOW);
    expect(last()?.get('search_in')).toBe('all');
  });

  it('n’a aucune violation d’accessibilité', async () => {
    const { container } = render(<AgencyInterventionsPage />, routes);
    await screen.findByRole('link', { name: 'Fuite sous l’évier' }, SLOW);
    await expectNoA11yViolations(container);
  });
});

describe('fiche d’intervention de l’agence', () => {
  it('reprend la planche : repères, description, suivi, informations et intervenant', async () => {
    vi.setSystemTime(new Date('2026-11-13T09:00:00Z'));
    render(<AgencyInterventionDetailPage id={api.IDS.intervention} />, { [`GET ${detailUrl}`]: { body: agencyDetail } });

    const title = await screen.findByRole('heading', { level: 1 }, SLOW);
    expect(title.textContent).toBe(`Fuite sous l'évier, ${agencyDetail.data.unit.reference}`);
    expect(screen.getByRole('region', { name: 'Échéance' }).textContent).toContain('dans 3 jours');
    expect(screen.getByRole('region', { name: 'Devis reçu' }).textContent).toContain('Plomberie Sanvi, le 13/11/2026');
    expect(screen.getByRole('region', { name: 'Plafond sans accord' }).textContent).toContain('accord du mandant requis');
    expect(screen.getByRole('button', { name: /Soumettre le devis/ })).toBeTruthy();
    expect(screen.getByRole('link', { name: /Écrire au locataire/ })).toBeTruthy();
    expect(screen.getByText('12 rue des Cheminots, 75012 Paris')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'MDT-2025-003' }).getAttribute('href')).toBe(`/mandats/${agencyDetail.data.mandate.id}`);
    expect(screen.getByText('En attente de la soumission du devis')).toBeTruthy();
    expect(screen.getByRole('link', { name: /Appeler/ }).getAttribute('href')).toBe('tel:0145000000');
    expect(screen.getByText('16/11/2026, matin')).toBeTruthy();
  });
});

describe('nouvelle intervention de l’agence', () => {
  const create = `POST ${listUrl}`;
  const context = { [`GET ${maintenanceUrl('/interventions/context')}`]: { body: contextBody }, [`GET ${maintenanceUrl('/suppliers')}`]: { body: api.suppliersPage } };

  async function choose(label: RegExp, option: RegExp) {
    await userEvent.click(screen.getByRole('combobox', { name: label }));
    await userEvent.click(await screen.findByRole('option', { name: option }, SLOW));
  }

  async function fill() {
    await userEvent.type(await screen.findByRole('textbox', { name: 'Sujet *' }, SLOW), 'Fuite évier');
    await waitFor(() => { expect(screen.getByRole('combobox', { name: /^Nature/ })).toBeTruthy(); });
    await choose(/^Bien/, new RegExp(api.LABELS.lot));
    await choose(/^Nature/, /Plomberie/);
    await userEvent.type(screen.getByRole('textbox', { name: 'Description *' }), 'De l’eau coule.');
  }

  it('annonce le plafond du mandat et crée sans qualifier quand rien n’est à figer', async () => {
    const { calls, push } = render(<AgencyInterventionFormPage />, { ...context, [create]: { status: 201, body: { data: { id: api.IDS.intervention } } } });
    await fill();

    expect(await screen.findByText(/Au-delà de 300\s€/, {}, SLOW)).toBeTruthy();
    expect(screen.getByText('Mandant : Marc Chevalier')).toBeTruthy();
    expect(screen.getByRole('status').textContent).toBe('5 champs obligatoires sur 5 remplis');
    await userEvent.click(screen.getByRole('button', { name: 'Créer l’intervention' }));

    await waitFor(() => { expect(push).toHaveBeenCalledWith(`/interventions/${api.IDS.intervention}`); });
    expect(calls.some((call) => call.path.endsWith('/qualify'))).toBe(false);
  });

  it('qualifie puis assigne avec la version relue', async () => {
    const reported = api.reportedDetail;
    const qualified = { data: { ...reported.data, status: 'qualified', lock_version: 2 } };
    let reads = 0;
    const { calls, push } = render(<AgencyInterventionFormPage />, {
      ...context,
      [create]: { status: 201, body: { data: { id: api.IDS.intervention } } },
      [`GET ${detailUrl}`]: () => ({ body: (reads++ === 0 ? reported : qualified) }),
      [`POST ${detailUrl}/qualify`]: { body: { data: { id: api.IDS.intervention } } },
      [`POST ${detailUrl}/assign`]: { body: { data: { id: api.IDS.intervention } } },
    });
    await fill();
    await userEvent.type(screen.getByRole('textbox', { name: 'Montant estimé' }), '380');
    await choose(/^Intervenant/, new RegExp(api.LABELS.supplier));
    await userEvent.click(screen.getByRole('button', { name: 'Créer l’intervention' }));

    await waitFor(() => { expect(push).toHaveBeenCalled(); }, SLOW);
    expect(calls.find((call) => call.path.endsWith('/qualify'))?.body).toMatchObject({ lock_version: 1, estimated_amount: 38000, responsibility: 'undetermined', priority: 'normal' });
    expect(calls.find((call) => call.path.endsWith('/assign'))?.body).toEqual({ lock_version: 2, supplier_party_id: api.IDS.supplierParty });
  });

  it('reprend une demande de locataire sans en créer une seconde', async () => {
    const { calls, push } = render(<AgencyInterventionFormPage />, {
      ...context,
      [`GET ${listUrl}`]: { body: agencyPage([{ ...api.interventionsPage.data[0], id: api.IDS.intervention, title: 'Prise HS', lock_version: 1 }]) },
      [`GET ${detailUrl}`]: { body: api.reportedDetail },
      [`POST ${detailUrl}/qualify`]: { body: { data: { id: api.IDS.intervention } } },
    });
    await userEvent.click(await screen.findByRole('button', { name: /Reprendre une demande du locataire/ }, SLOW));
    await userEvent.click(await screen.findByRole('button', { name: 'Reprendre la demande Prise HS' }, SLOW));
    await userEvent.click(screen.getByRole('button', { name: 'Créer l’intervention' }));

    await waitFor(() => { expect(push).toHaveBeenCalled(); }, SLOW);
    expect(calls.some((call) => call.method === 'POST' && call.path === listUrl)).toBe(false);
    expect(calls.find((call) => call.path === listUrl)?.search.get('origin')).toBe('tenant');
  });

  it('refuse un format de photo non prévu, envoie les autres et dit celles qui ont échoué', async () => {
    const { calls, push } = render(<AgencyInterventionFormPage />, {
      ...context,
      [create]: { status: 201, body: { data: { id: api.IDS.intervention } } },
      [`POST ${detailUrl}/files`]: { status: 422, body: { type: 'about:blank', title: 'x', status: 422, code: 'validation_failed', detail: 'refusée' } },
    });
    await fill();
    const input = screen.getByLabelText<HTMLInputElement>('Ajouter des photos');
    await userEvent.upload(input, [new File(['a'], 'fuite.jpg', { type: 'image/jpeg' }), new File(['b'], 'note.pdf', { type: 'application/pdf' })], { applyAccept: false });

    expect(screen.getByRole('alert').textContent).toContain('JPEG ou PNG');
    expect(within(screen.getByRole('list', { name: 'Photos ajoutées' })).getAllByRole('listitem')).toHaveLength(1);
    await userEvent.click(screen.getByRole('button', { name: 'Créer l’intervention' }));

    await waitFor(() => { expect(push).toHaveBeenCalled(); }, SLOW);
    expect(calls.filter((call) => call.path.endsWith('/files'))).toHaveLength(1);
  });
});
