import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { FROZEN_NOW, norm, renderLot } from '../../../test/lots';
import { BailDetailPage } from './BailDetailPage';
import { LeaseNextActions } from './BailPanels';

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(FROZEN_NOW);
});
afterEach(() => {
  vi.useRealTimers();
});

describe('fiche du bail : planche de l’espace agence', () => {
  it('annonce le logement et le locataire en titre, et le détail du bail en sous-titre', async () => {
    renderLot(<BailDetailPage id="apt-a1" />);
    expect(await screen.findByRole('heading', { name: 'Apt A1, Koffi Adjovi' })).toBeTruthy();
    expect(norm(screen.getByText(/^Bail BL-2023-0007 ·/).textContent)).toBe('Bail BL-2023-0007 · Apt A1, Les Tilleuls · Location vide, loi de 1989 · du 01/04/2023 au 31/03/2029');
  });

  it('sépare le loyer hors charges des provisions, affiche le reste dû et le paiement à enregistrer', async () => {
    renderLot(<BailDetailPage id="apt-a1" />);
    await screen.findByRole('heading', { name: 'Apt A1, Koffi Adjovi' });
    expect(norm(screen.getByRole('region', { name: 'Loyer charges comprises' }).textContent)).toContain('850 €770 € de loyer et 80 € de provisions');
    expect(norm(screen.getByRole('region', { name: 'Reste dû' }).textContent)).toBe('Reste dû850 €Loyer en retard');
    const conditions = screen.getByRole('region', { name: 'Conditions' });
    expect(norm(conditions.textContent)).toContain('Loyer hors charges770 €Provisions pour charges80 €');
    const payments = screen.getAllByRole('link', { name: 'Enregistrer un paiement' });
    expect(payments.length).toBeGreaterThan(0);
    for (const link of payments) expect(link.getAttribute('href')).toBe('/finances/encaissements/nouveau?locataire=koffi-adjovi');
  });

  it('ouvre l’onglet Échéances avec toutes les échéances émises et le lien vers l’échéancier', async () => {
    renderLot(<BailDetailPage id="apt-a1" />);
    const tab = await screen.findByRole('tab', { name: /Échéances/ });
    expect(await within(tab).findByText('44')).toBeTruthy();
    await userEvent.click(tab);
    const table = await screen.findByRole('table', { name: 'Échéances du bail' });
    expect(within(table).getAllByRole('row')).toHaveLength(45);
    expect(norm(within(table).getAllByRole('row')[1]?.textContent)).toContain('01/11/2026850 €0 €850 €Impayé');
    expect(screen.getByRole('link', { name: 'Ouvrir l’échéancier' }).getAttribute('href')).toBe('/baux/apt-a1/echeancier');
  });

  it('ouvre l’onglet Sortie avec le préavis enregistré et le lien de suivi', async () => {
    renderLot(<BailDetailPage id="studio-2e" />);
    await userEvent.click(await screen.findByRole('tab', { name: 'Sortie' }));
    const panel = await screen.findByRole('region', { name: 'Sortie du locataire' });
    expect(norm(panel.textContent)).toContain('Préavislettre recommandée, reçu le 30/10/2026Départ31/12/2026MotifRetour à l’étranger');
    expect(within(panel).getByRole('link', { name: 'Suivre la sortie' }).getAttribute('href')).toBe('/baux/studio-2e/sortie');
  });

  it('indique l’absence de préavis et propose d’ouvrir la sortie', async () => {
    renderLot(<BailDetailPage id="apt-a1" />);
    await userEvent.click(await screen.findByRole('tab', { name: 'Sortie' }));
    const panel = await screen.findByRole('region', { name: 'Sortie du locataire' });
    expect(norm(panel.textContent)).toContain('Aucun préavis enregistré pour ce bail.');
    expect(within(panel).getByRole('link', { name: 'Préavis et sortie' }).getAttribute('href')).toBe('/baux/apt-a1/sortie');
  });
});

describe('prochaines actions du bail', () => {
  const action = (index: number) => ({ id: `a-${String(index)}`, title: `Action ${String(index)}`, detail: 'Avant fin', tone: 'info' as const, badge: { label: 'Bientôt', tone: 'info' as const } });

  it('limite l’aperçu à trois actions et déplie le reste avec « Tout voir »', async () => {
    render(<LeaseNextActions actions={[1, 2, 3, 4].map(action)} />);
    expect(screen.queryByText('Action 4')).toBeNull();
    await userEvent.click(screen.getByRole('button', { name: 'Tout voir, 4' }));
    expect(screen.getByText('Action 4')).toBeTruthy();
    await userEvent.click(screen.getByRole('button', { name: 'Voir moins' }));
    expect(screen.queryByText('Action 4')).toBeNull();
  });

  it('n’affiche pas « Tout voir » quand tout tient dans l’aperçu', () => {
    render(<LeaseNextActions actions={[1, 2, 3].map(action)} />);
    expect(screen.getByText('Action 3')).toBeTruthy();
    expect(screen.queryByRole('button', { name: /Tout voir/ })).toBeNull();
  });
});
