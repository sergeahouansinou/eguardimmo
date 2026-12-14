import { screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { TENANT_IDS } from './api/fixtures';
import { AgencyLocataireDetailPage } from './screens';
import { detailRoutes, orgPath, renderAgency } from './testing';

const norm = (text: string | null | undefined): string => (text ?? '').replace(/\s/g, ' ');

afterEach(() => {
  vi.unstubAllGlobals();
});

describe('fiche locataire de l’agence', () => {
  it('affiche l’en-tête, la dette, les indicateurs et les cartes à partir de l’API', async () => {
    const api = renderAgency(<AgencyLocataireDetailPage id={TENANT_IDS.louis} />, detailRoutes());

    expect(await screen.findByRole('heading', { level: 1, name: 'Louis Petit' })).toBeTruthy();
    expect(screen.getAllByText('Loyer en retard')).toHaveLength(2);
    expect(screen.getByText('Espace locataire actif')).toBeTruthy();
    expect(norm(document.body.textContent)).toContain('Particulier · Locataire depuis le 01/04/2026 · Studio 4, 5 rue Vendôme, 69006 Lyon');
    expect(norm(screen.getByRole('alert').textContent)).toContain('Dette de 450,00 € depuis 12 jours');

    const summary = screen.getByRole('region', { name: 'Synthèse du locataire' });
    expect(norm(summary.textContent)).toContain('−450,00 €');
    expect(norm(summary.textContent)).toContain('400,00 € de loyer et 50,00 € de provisions');
    expect(norm(summary.textContent)).toContain('7 échéances sur 8');
    expect(norm(summary.textContent)).toContain('31/03/2027');

    const payments = await screen.findByRole('region', { name: 'Derniers paiements' });
    await waitFor(() => { expect(norm(payments.textContent)).toContain('Échéance de novembre'); });
    expect(norm(payments.textContent)).toContain('Impayé');
    expect(norm(payments.textContent)).toContain('03/10/2026');
    expect(norm(payments.textContent)).toContain('Tout voir, 8');

    expect(await screen.findByText('piece-identite.pdf')).toBeTruthy();
    expect(screen.getByText('À renouveler le 31/03/2027')).toBeTruthy();
    expect(await screen.findByText('Je règle le 15/11')).toBeTruthy();
    expect(screen.queryByText('Fil d’un autre locataire')).toBeNull();
    expect(norm(screen.getByRole('region', { name: 'Coordonnées' }).textContent)).toContain('IBAN •••• 5530');
    expect(screen.getByRole('region', { name: 'Garants du bail en cours' })).toBeTruthy();
    expect(api.callsTo('/conversations')[0]?.search.get('lease_id')).toBe(TENANT_IDS.lease);
  });

  it('garde les actions, l’onglet Paiements et ouvre le compte fourni par l’application', async () => {
    const user = userEvent.setup();
    renderAgency(<AgencyLocataireDetailPage id={TENANT_IDS.louis} />, detailRoutes(), {
      tenantAccountPage: ({ partyName, frame }) => frame(<p>{`Compte de ${partyName}`}</p>),
    });
    await screen.findByRole('heading', { level: 1, name: 'Louis Petit' });

    expect(screen.getAllByRole('link', { name: 'Enregistrer un paiement' })[0]?.getAttribute('href')).toContain(`bail=${TENANT_IDS.lease}`);
    expect(await screen.findByRole('button', { name: 'Relancer' })).toBeTruthy();

    await user.click(screen.getByRole('button', { name: 'Plus d’actions sur le locataire' }));
    for (const label of ['Modifier', 'Créer un bail', 'Générer un courrier', 'Relancer par courrier', 'Archiver']) {
      expect(screen.getByRole('menuitem', { name: label })).toBeTruthy();
    }
    await user.keyboard('{Escape}');

    expect(screen.getByRole('tab', { name: 'Paiements' })).toBeTruthy();
    await user.click(screen.getByRole('button', { name: 'Voir le compte' }));
    expect(screen.getByText('Compte de Louis Petit')).toBeTruthy();
  });

  it('ouvre directement le compte avec ?onglet=compte', async () => {
    renderAgency(<AgencyLocataireDetailPage id={TENANT_IDS.louis} />, detailRoutes(), {
      search: new URLSearchParams('onglet=compte'),
      tenantAccountPage: ({ partyName, frame }) => frame(<p>{`Compte de ${partyName}`}</p>),
    });

    expect(await screen.findByText('Compte de Louis Petit')).toBeTruthy();
  });

  it('annonce un locataire introuvable sur une réponse 404', async () => {
    renderAgency(<AgencyLocataireDetailPage id={TENANT_IDS.louis} />, {
      [`GET ${orgPath(`/reporting/tenants/${TENANT_IDS.louis}`)}`]: { status: 404, body: { title: 'Introuvable', status: 404, code: 'party_not_found' } },
    });

    expect(await screen.findByText('Ce locataire n’existe pas')).toBeTruthy();
  });
});
