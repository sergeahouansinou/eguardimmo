import { QueryClient } from '@tanstack/react-query';
import { screen, waitFor, within } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { norm } from '../../../test/lots';
import { AgencyHomePage } from './AgencyHomePage';
import * as api from './api/responses.fixtures';
import { LandlordHomePage } from './LandlordHomePage';
import * as funds from '../finances/ownerfunds/overview/fixtures';
import { homeRoutes, orgUrl, renderReporting, reportingUrl } from './testing';

const SLOW = { timeout: 4000 };

const card = async (name: string) => {
  const section = (await screen.findByRole('heading', { name }, SLOW)).closest('section');
  if (!section) throw new Error(`carte « ${name} » introuvable`);
  return section;
};

const kpi = (name: string) => screen.findByRole('region', { name }, SLOW);

const kpiText = (name: string, expected: string) =>
  waitFor(() => { expect(norm(screen.getByRole('region', { name }).textContent)).toContain(expected); }, SLOW);

describe('accueil agence', () => {
  it('affiche l’en-tête et les quatre indicateurs avec les montants du serveur', async () => {
    const { container, callsTo } = renderReporting(<AgencyHomePage />, homeRoutes());
    expect(await screen.findByText('Bonjour Marc', undefined, SLOW)).toBeTruthy();
    await waitFor(() => { expect(norm(container.textContent)).toContain('6 mandants, 14 lots sous mandat'); }, SLOW);
    expect(norm(container.textContent)).toContain('Agence Delmas · ');

    await kpiText('Loyers encaissés, novembre', 'sur 700 € appelés');
    await kpiText('Honoraires du mois', '156 €');
    expect(norm((await kpi('Honoraires du mois')).textContent)).toContain('selon chaque mandat');
    await kpiText('Impayés', '960 €');
    expect(norm((await kpi('Impayés')).textContent)).toContain('2 locataires');
    await kpi('Reversements en attente');
    expect(callsTo('GET', reportingUrl('/home/landlord'))).toHaveLength(0);
    expect(callsTo('GET', reportingUrl('/mandates'))[0]?.search.get('view')).toBe('renewal');
    expect(callsTo('GET', orgUrl('/documents/certificates'))[0]?.search.get('subject_type')).toBe('organization');
    await expectNoA11yViolations(container);
  });

  it('détaille le barème des honoraires quand tous les mandats partagent le même', async () => {
    const fees = { data: { ...funds.feesOverview.data, schedule: { kind: 'percentage', basis_points: 700, base: 'rent', tax_mode: 'incl_tax', matching: 2, total: 2 } } };
    renderReporting(<AgencyHomePage />, { ...homeRoutes(), [`GET ${reportingUrl('/funds/fees')}`]: { body: fees } });
    await kpiText('Honoraires du mois', '7 % TTC des loyers encaissés');
  });

  it('retombe sur les honoraires comptabilisés hors taxes quand le calcul n’est pas disponible', async () => {
    renderReporting(<AgencyHomePage />, { ...homeRoutes(), [`GET ${reportingUrl('/funds/fees')}`]: { status: 403, body: api.problem('forbidden', 'x') } });
    await kpiText('Honoraires du mois', 'hors taxes, mois clos');
    expect(norm((await kpi('Honoraires du mois')).textContent)).toContain('49 €');
  });

  it('liste les reversements dus avec leur état et renvoie vers le tableau complet', async () => {
    renderReporting(<AgencyHomePage />, homeRoutes());
    const table = await screen.findByRole('table', { name: /^Reversements d/ }, SLOW);
    expect(within(table).getAllByRole('columnheader').map((header) => header.textContent)).toEqual(['Mandant', 'Lots', 'Encaissé', 'Honoraires', 'À reverser', 'État']);
    const due = funds.payoutsOverview.data.rows.filter((row) => row.state !== 'nothing_due');
    expect(within(table).getAllByRole('row')).toHaveLength(due.length + 1);
    const section = await card(table.getAttribute('aria-label') ?? '');
    expect(within(section).getByRole('link', { name: `Tout voir, ${String(due.length)}` }).getAttribute('href')).toBe('/finances/reversements');
  });

  it('résume la conformité, signale la pièce à renouveler et n’invente pas la pièce absente', async () => {
    renderReporting(<AgencyHomePage />, homeRoutes());
    expect(await screen.findByText('Responsabilité civile professionnelle, à renouveler', undefined, SLOW)).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Voir la conformité' }).getAttribute('href')).toBe('/conformite');
    const section = await card('Conformité');
    await waitFor(() => { expect(norm(section.textContent)).toContain('Fonds des mandants couverts'); }, SLOW);
    const rows = within(section).getAllByRole('listitem').map((row) => norm(row.textContent));
    expect(rows).toEqual([
      'Carte professionnelleValable jusqu’au 30/06/2028Valide',
      'Garantie financièreAucune pièce enregistréeManquante',
      'Assurance RCPÉchéance le 31/12/2026À renouveler',
      'Comptes mandantsFonds des mandants couvertsConforme',
    ]);
  });

  it('ne déclare pas conforme un cantonnement sans compte mandants', async () => {
    const trust = { data: { ...funds.trustByMandant.data, kpis: { ...funds.trustByMandant.data.kpis, bank: null } } };
    renderReporting(<AgencyHomePage />, { ...homeRoutes(), [`GET ${reportingUrl('/funds/trust')}`]: { body: trust } });
    const section = await card('Conformité');
    await waitFor(() => { expect(norm(section.textContent)).toContain('Non vérifiable'); }, SLOW);
    expect(norm(section.textContent)).not.toContain('Conforme');
  });

  it('liste les mandats à renouveler avec mandant, échéance et lots', async () => {
    renderReporting(<AgencyHomePage />, homeRoutes());
    const section = await card('Mandats à renouveler');
    const rows = await within(section).findAllByRole('listitem', undefined, SLOW);
    expect(rows).toHaveLength(2);
    expect(norm(rows[0]?.textContent)).toContain('Hélène Roussel, mandat M-2023-0071Expire le 31/12/2026 · 2 lots');
    expect(within(section).getByRole('link', { name: 'Renouveler le mandat M-2023-0071' }).getAttribute('href')).toBe(`/mandats/${api.IDS.mandate}`);
    expect(within(section).getByRole('link', { name: 'Tout voir, 2' }).getAttribute('href')).toBe('/mandats?etat=a_renouveler');
  });

  it('liste les plus gros impayés par mandant', async () => {
    const { callsTo } = renderReporting(<AgencyHomePage />, homeRoutes());
    const section = await card('Impayés par mandant');
    const rows = await within(section).findAllByRole('listitem', undefined, SLOW);
    expect(norm(rows[0]?.textContent)).toContain('Famille Bernard, APT-7Louis Petit · 15 jours510 €');
    expect(norm(rows[1]?.textContent)).toContain('Sans mandant, BL-2026-0014Anaïs Roux · 12 jours450 €');
    expect(within(section).getByRole('link', { name: 'Tout voir, 2' }).getAttribute('href')).toBe('/finances/impayes');
    expect(callsTo('GET', orgUrl('/recovery/debts'))[0]?.search.get('sort')).toBe('outstanding');
  });

  it('signale l’absence de mandat à renouveler', async () => {
    const empty = { ...api.renewals, data: [], meta: { ...api.renewals.meta, total: 0 } };
    renderReporting(<AgencyHomePage />, { ...homeRoutes(), [`GET ${reportingUrl('/mandates')}`]: { body: empty } });
    expect(await screen.findByText('Aucun mandat n’arrive à échéance.', undefined, SLOW)).toBeTruthy();
  });

  it('propose la génération aux rôles de gestion et la masque à un organisation sans type agence', async () => {
    const first = renderReporting(<AgencyHomePage />, homeRoutes());
    expect(await screen.findByRole('link', { name: /Générer les comptes rendus/ }, SLOW)).toBeTruthy();
    expect(screen.getByRole('link', { name: /Nouveau mandat/ }).getAttribute('href')).toBe('/mandats/nouveau');
    first.unmount();
    renderReporting(<AgencyHomePage />, homeRoutes(), { kind: 'individual' });
    await screen.findByText('Bonjour Marc', undefined, SLOW);
    expect(screen.queryByRole('link', { name: /Générer les comptes rendus/ })).toBeNull();
    expect(screen.queryByRole('link', { name: /Nouveau mandat/ })).toBeNull();
  });

  it('ne propose à un comptable que la lecture des mandats', async () => {
    renderReporting(<AgencyHomePage />, homeRoutes(), { role: 'accountant' });
    expect(await screen.findByRole('link', { name: 'Voir le mandat M-2023-0071' }, SLOW)).toBeTruthy();
    expect(screen.queryByRole('link', { name: /Nouveau mandat/ })).toBeNull();
  });

  it('une carte en erreur n’empêche pas les autres de s’afficher', async () => {
    const routes = { ...homeRoutes(), [`GET ${reportingUrl('/home/agency-kpis')}`]: { status: 500, body: api.problem('server_error', 'x') } };
    renderReporting(<AgencyHomePage />, routes);
    expect(await screen.findByText('Les loyers du mois n’ont pas pu être chargés', undefined, SLOW)).toBeTruthy();
    await screen.findByRole('table', { name: /^Reversements d/ }, SLOW);
    await kpiText('Impayés', '960 €');
  });
});

describe('valeurs financières', () => {
  it('ne reste pas en cache au-delà de la requête : un nouvel affichage relit le serveur', async () => {
    const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const first = renderReporting(<AgencyHomePage />, homeRoutes(), { queryClient });
    await screen.findByRole('table', { name: /^Reversements d/ }, SLOW);
    expect(first.callsTo('GET', reportingUrl('/funds/payouts'))).toHaveLength(1);
    first.unmount();
    await waitFor(() => { expect(queryClient.getQueryCache().findAll({ queryKey: ['gestion', 'reporting'] })).toHaveLength(0); }, SLOW);
    const second = renderReporting(<AgencyHomePage />, homeRoutes(), { queryClient });
    await screen.findByRole('table', { name: /^Reversements d/ }, SLOW);
    expect(second.callsTo('GET', reportingUrl('/funds/payouts'))).toHaveLength(1);
  });
});

describe('accueil bailleur autonome', () => {
  it('affiche les faits du serveur : loyers, impayés, lots vacants, baux, suivi', async () => {
    const { container, callsTo } = renderReporting(<LandlordHomePage />, homeRoutes(), { kind: 'individual' });
    const text = await waitFor(() => {
      const body = norm(container.textContent);
      expect(body).toContain('Lots vacants');
      expect(body).toContain('Baux arrivant à échéance');
      expect(body).toContain('3 interventions ouvertes');
      return body;
    }, SLOW);
    expect(text).toContain('sur 700 € appelés');
    expect(text).toContain('4 pièces de conformité à renouveler');
    await screen.findByRole('table', { name: 'Impayés par ancienneté' }, SLOW);
    expect(callsTo('GET', reportingUrl('/home/agency-kpis'))).toHaveLength(0);
    await expectNoA11yViolations(container);
  });

  it('une panne de la carte bailleur est signalée sans masquer les impayés', async () => {
    const routes = { ...homeRoutes(), [`GET ${reportingUrl('/home/landlord')}`]: { status: 503, body: api.problem('x', 'x') } };
    renderReporting(<LandlordHomePage />, routes, { kind: 'individual' });
    expect(await screen.findByText('Les lots vacants n’ont pas pu être chargés', undefined, SLOW)).toBeTruthy();
    await screen.findByRole('table', { name: 'Impayés par ancienneté' }, SLOW);
  });
});
