import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import * as api from '../api/responses.fixtures';
import { orgPath } from '../../orgapi/testing';
import type { MockRoute } from '../api/testing';
import { certificatesUrl, documentsUrl, listRoutes, renderConformite, typesUrl } from '../testing';
import { AgencyCertificatePage } from './AgencyCertificatePage';
import { AgencyCertificatesPage } from './AgencyCertificatesPage';

const insurance = {
  ...api.certificateBoiler.data,
  type: { ...api.certificateBoiler.data.type, label: 'Assurance RCP' },
  issuer: { id: api.IDS.file, name: 'Mercier Assurances Pro' },
  expires_on: '2099-12-31',
};
const guarantee = {
  ...api.certificateValid.data,
  type: { ...api.certificateValid.data.type, label: 'Garantie financière' },
  values: { guaranteed_amount: 12000000 },
  expires_on: '2099-01-01',
};
const summaryUrl = documentsUrl('/certificates/summary');
const summary = {
  data: { total: 5, with_file: 4, valid: 4, to_renew: 1, expired: 0, professional_card_valid: true, next_expiry: { days: 48, certificate: insurance }, alerts: [insurance] },
};
const organization = { [`GET ${orgPath(api.IDS.org, '')}`]: { body: { data: { currency: 'EUR' } } } };
const page = (data: unknown[]) => ({ ...api.certificatesEmpty, data });
const routes = (extra: Record<string, MockRoute> = {}): Record<string, MockRoute> => ({
  ...listRoutes(page([insurance, guarantee])),
  [`GET ${summaryUrl}`]: { body: summary },
  [`GET ${typesUrl}`]: { body: api.certificateTypes },
  ...organization,
  ...extra,
});
const table = () => screen.findByRole('table', { name: 'Pièces de conformité' });
const kpi = (label: string) => screen.findByRole('region', { name: label });

describe('Conformité de l’agence', () => {
  it('reprend la planche : alerte, indicateurs, colonnes et carte des rappels', async () => {
    const { container, callsTo } = renderConformite(<AgencyCertificatesPage />, routes());
    const grid = await table();

    expect(within(grid).getAllByRole('columnheader').map((header) => header.textContent)).toEqual(['Pièce', 'Référence', 'Échéance', 'Reste', 'État', 'Actions']);
    expect(await screen.findByText('Assurance RCP, à renouveler')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Voir la pièce' }).getAttribute('href')).toBe(`/conformite/${insurance.id}`);
    expect((await kpi('Pièces suivies')).textContent).toContain('1 sans justificatif');
    expect((await kpi('Valides')).textContent).toContain('dont la carte professionnelle');
    expect((await kpi('À renouveler')).textContent).toContain('Assurance RCP');
    expect((await kpi('Prochaine échéance')).textContent).toContain('31/12/2099');
    expect((await kpi('Prochaine échéance')).textContent).toContain('dans 48 jours');
    expect(await within(grid).findByText(/^Montant garanti : 120\s000\s€$/)).toBeTruthy();
    expect(within(grid).getByText('Mercier Assurances Pro')).toBeTruthy();
    expect(screen.getByRole('region', { name: 'Rappels d’échéance' }).textContent).toContain('E-mail et notification dans l’application');
    for (const call of [callsTo('GET', summaryUrl)[0], callsTo('GET', certificatesUrl)[0]]) {
      expect(call?.search.get('subject_type')).toBe('organization');
      expect(call?.search.get('subject_id')).toBe(api.IDS.org);
    }
    await expectNoA11yViolations(container);
  });

  it('trie par pièce et élargit la liste à tous les objets', async () => {
    const { callsTo } = renderConformite(<AgencyCertificatesPage />, routes());
    const grid = await table();
    const first = () => within(screen.getByRole('table', { name: 'Pièces de conformité' })).getAllByRole('row')[1]?.textContent ?? '';

    await userEvent.click(within(grid).getByRole('button', { name: 'Pièce' }));
    expect(first()).toContain('Assurance RCP');
    await userEvent.click(within(grid).getByRole('button', { name: 'Pièce' }));
    expect(first()).toContain('Garantie financière');

    await userEvent.click(screen.getByRole('button', { name: /^Concerne/ }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Tous les objets' }));
    await waitFor(() => { expect(callsTo('GET', certificatesUrl).some((call) => !call.search.has('subject_type'))).toBe(true); });
    await waitFor(() => { expect(callsTo('GET', summaryUrl).some((call) => !call.search.has('subject_type'))).toBe(true); });
  });

  it('ouvre le renouvellement depuis le menu et masque les écritures au comptable', async () => {
    const owner = renderConformite(<AgencyCertificatesPage />, routes());
    await table();
    await userEvent.click(screen.getByRole('button', { name: /^Plus d’actions, Assurance RCP/ }));
    expect(await screen.findByRole('menuitem', { name: 'Renouveler' })).toBeTruthy();
    owner.unmount();

    renderConformite(<AgencyCertificatesPage />, routes(), { role: 'accountant' });
    await table();
    expect(screen.queryByRole('button', { name: 'Ajouter une pièce' })).toBeNull();
  });

  it('signale l’échec des indicateurs sans les inventer', async () => {
    renderConformite(<AgencyCertificatesPage />, routes({ [`GET ${summaryUrl}`]: { status: 403, body: api.problemForbidden } }));
    expect(await screen.findByText('Les indicateurs de conformité n’ont pas pu être chargés')).toBeTruthy();
    expect(screen.queryByRole('region', { name: 'Pièces suivies' })).toBeNull();
  });
});

describe('Pièce de conformité de l’agence', () => {
  const current = { ...insurance, replaces_id: api.IDS.expired };
  const previous = { ...insurance, id: api.IDS.expired, reference: 'RCP-2025', issued_on: '2024-12-01', replaced_by_id: current.id };
  const detail = (extra: Record<string, MockRoute> = {}) =>
    routes({
      [`GET ${documentsUrl(`/certificates/${current.id}`)}`]: { body: { data: current } },
      [`GET ${documentsUrl(`/certificates/${current.id}/history`)}`]: { body: { data: [current, previous] } },
      [`GET ${summaryUrl}`]: { body: { data: { ...summary.data, alerts: [current, { ...guarantee, state: 'to_renew' }] } } },
      ...extra,
    });

  it('montre titre, sous-titre, historique, fiche et renouvellement', async () => {
    const { container } = renderConformite(<AgencyCertificatePage id={current.id} />, detail());

    expect(await screen.findByRole('heading', { level: 1, name: 'Assurance RCP' })).toBeTruthy();
    expect(screen.getByText('CH-2025 · Mercier Assurances Pro · valable jusqu’au 31/12/2099')).toBeTruthy();
    const history = await screen.findByRole('region', { name: 'Historique' });
    expect(await within(history).findByText('Pièce renouvelée')).toBeTruthy();
    expect(within(history).getByRole('link', { name: 'Voir la pièce du 01/12/2024' }).getAttribute('href')).toBe(`/conformite/${previous.id}`);
    const facts = screen.getByRole('region', { name: 'La pièce' });
    for (const term of ['Titulaire', 'Numéro', 'Émetteur', 'Délivrée le', 'Échéance']) expect(within(facts).getByText(term)).toBeTruthy();
    const renewal = screen.getByRole('region', { name: 'Renouvellement' });
    expect(await within(renewal).findByRole('button', { name: 'Renouveler « Garantie financière »' })).toBeTruthy();
    expect(within(renewal).getByRole('button', { name: 'Renouveler « Assurance RCP »' })).toBeTruthy();
    await expectNoA11yViolations(container);
  });

  it('signale une pièce introuvable', async () => {
    renderConformite(<AgencyCertificatePage id={api.IDS.dpe} />, detail({ [`GET ${documentsUrl(`/certificates/${api.IDS.dpe}`)}`]: { status: 404, body: api.problemCertificateNotFound } }));
    expect(await screen.findByText('Cette pièce n’existe pas')).toBeTruthy();
  });
});
