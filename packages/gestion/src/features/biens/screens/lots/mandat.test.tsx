import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { createApiBiensSource } from '../../api/apiSource';
import * as api from '../../api/responses.fixtures';
import { org, readRoutes } from '../../api/support';
import { mockApi } from '../../api/testing';
import type { MockRoute } from '../../api/testing';
import { renderBiens } from '../../testing/harness';
import { LotFiche } from './LotFiche';
import { LotOverview } from './LotOverview';
import { LotsScreen } from './LotsScreen';

const download = vi.hoisted(() => vi.fn<(name: string, content: string) => void>());
vi.mock('../../lib/files', async (original) => ({ ...(await original<typeof import('../../lib/files')>()), downloadFile: download }));

afterEach(() => {
  download.mockClear();
});

const writeToTenant = vi.fn(({ partyName }: { partyName: string }) => <button type="button">{`Écrire à ${partyName}`}</button>);

function renderApiLot(ui: React.ReactElement, mandat: boolean) {
  const routes: Record<string, MockRoute> = {
    ...readRoutes(),
    [`GET ${org('/leases')}`]: { body: api.pageOf('/leases', []) },
    [`GET ${org(`/units/${api.IDS.unit}/ownerships`)}`]: { body: { data: [api.ownership] } },
    [`GET ${org(`/leases/${api.IDS.lease}`)}`]: { body: api.detail(api.leaseCurrent) },
  };
  const mock = mockApi(routes);
  const source = createApiBiensSource({ client: mock.client, organizationId: api.IDS.org });
  return renderBiens(ui, { source, pathname: `/biens/${api.IDS.unit}`, ...(mandat ? { mandat: { writeToTenant } } : {}) });
}

describe('liste des biens sous mandat', () => {
  it('titre, bouton d’ajout et cartes de synthèse du portefeuille', async () => {
    renderBiens(<LotsScreen />, { mandat: {} });
    await screen.findByRole('table', { name: 'Liste des lots' });
    expect(screen.getByRole('heading', { level: 1, name: 'Biens sous mandat' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Ajouter un bien' }).getAttribute('href')).toBe('/biens/nouveau');
    expect(screen.queryByRole('link', { name: 'Ajouter un lot' })).toBeNull();
    const lots = screen.getByRole('region', { name: 'Lots sous mandat' });
    expect(within(lots).getByText('14')).toBeTruthy();
    const rents = screen.getByRole('region', { name: 'Loyers appelés' });
    expect(within(rents).getByText(/charges comprises, par mois/)).toBeTruthy();
    expect(within(rents).queryByText('—')).toBeNull();
  });

  it('garde l’intitulé standard hors mandat', async () => {
    renderBiens(<LotsScreen />);
    await screen.findByRole('table', { name: 'Liste des lots' });
    expect(screen.getByRole('heading', { level: 1, name: 'Biens' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Ajouter un lot' })).toBeTruthy();
    expect(screen.queryByRole('button', { name: 'Exporter' })).toBeNull();
    expect(screen.queryByRole('region', { name: 'Lots sous mandat' })).toBeNull();
  });

  it('exporte en CSV les seuls lots affichés après filtrage', async () => {
    renderBiens(<LotsScreen />, { mandat: {} });
    await screen.findByRole('table', { name: 'Liste des lots' });
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher un lot' }), 'Adjovi');
    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));
    expect(download).toHaveBeenCalledTimes(1);
    const [name, content] = download.mock.calls[0] ?? [];
    expect(name).toBe('biens-sous-mandat.csv');
    const lines = (content ?? '').split(/\r?\n/).filter((line) => line !== '');
    expect(lines).toHaveLength(2);
    expect(lines[1]).toContain('Koffi Adjovi');
  });

  it('affiche « Non disponible » quand le serveur ne fournit aucun loyer', async () => {
    const mock = mockApi(readRoutes());
    const source = createApiBiensSource({ client: mock.client, organizationId: api.IDS.org });
    renderBiens(<LotsScreen />, { source, mandat: {} });
    await screen.findByRole('table', { name: 'Liste des lots' });
    const rents = screen.getByRole('region', { name: 'Loyers appelés' });
    expect(within(rents).getByText('—')).toBeTruthy();
    expect(within(rents).getByText('Non disponible')).toBeTruthy();
    expect(within(screen.getByRole('region', { name: 'Lots sous mandat' })).getByText('3')).toBeTruthy();
  });
});

describe('fiche d’un bien sous mandat', () => {
  it('propose Résumé, Écrire au locataire et Enregistrer un paiement', async () => {
    renderApiLot(<LotFiche id={api.IDS.unit}><LotOverview id={api.IDS.unit} /></LotFiche>, true);
    expect(await screen.findByRole('heading', { level: 1, name: 'A12' })).toBeTruthy();
    expect(screen.getByRole('tab', { name: 'Résumé' }).getAttribute('aria-selected')).toBe('true');
    expect(screen.queryByRole('tab', { name: 'Vue d’ensemble' })).toBeNull();
    expect(await screen.findByRole('button', { name: 'Écrire à Awa Diallo' })).toBeTruthy();
    expect(writeToTenant).toHaveBeenCalledWith({
      partyId: api.tenant.id,
      partyName: 'Awa Diallo',
      leases: [{ id: api.IDS.lease, label: 'Bail A12' }],
      defaultLeaseId: api.IDS.lease,
    });
    expect(screen.getByRole('link', { name: 'Enregistrer un paiement' }).getAttribute('href')).toBe('/finances/encaissements/nouveau');
  });

  it('affiche le loyer charges comprises et le dépôt de garantie du bail en cours', async () => {
    renderApiLot(<LotOverview id={api.IDS.unit} />, true);
    const rent = await screen.findByRole('region', { name: 'Loyer charges comprises' });
    expect(rent.textContent).toContain('940');
    expect(rent.textContent).toContain('880');
    expect(rent.textContent).toContain('60');
    const deposit = screen.getByRole('region', { name: 'Dépôt de garantie' });
    expect(deposit.textContent).toContain('850');
    expect(deposit.textContent).toContain('Détenu depuis le 01/01/2026');
  });

  it('ne change rien hors mandat', async () => {
    renderApiLot(<LotFiche id={api.IDS.unit}><LotOverview id={api.IDS.unit} /></LotFiche>, false);
    expect(await screen.findByRole('heading', { level: 1, name: 'A12' })).toBeTruthy();
    expect(screen.getByRole('tab', { name: 'Vue d’ensemble' })).toBeTruthy();
    expect(screen.queryByRole('link', { name: 'Enregistrer un paiement' })).toBeNull();
    expect(screen.queryByRole('region', { name: 'Dépôt de garantie' })).toBeNull();
  });
});
