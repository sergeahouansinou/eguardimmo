import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../test/axe';
import type { DataSearch, SearchOutcome } from '../config/types';
import { CommandPalette } from './CommandPalette';

const PAGES = [{ href: '/finances/impayes', label: 'Impayés' }, { href: '/locataires', label: 'Locataires' }];

const OUTCOME: SearchOutcome = {
  groups: [
    { id: 'locataires', label: 'Locataires', hits: [{ id: 't1', label: 'Anaïs Roux', detail: 'Locataire · bail B-2026-007', href: '/locataires/t1' }] },
    { id: 'dettes', label: 'Dettes', hits: [{ id: 't1', label: 'Dette d’Anaïs Roux', detail: '12 jours de retard', meta: '450 €', href: '/locataires/t1' }] },
    { id: 'biens', label: 'Biens', hits: [] },
  ],
  failed: [],
};

function renderPalette(search?: DataSearch) {
  const onNavigate = vi.fn();
  const view = render(<CommandPalette pages={PAGES} placeholder="Rechercher" note="Note" open onOpenChange={vi.fn()} onNavigate={onNavigate} search={search} />);
  return { ...view, onNavigate, user: userEvent.setup() };
}

const input = () => screen.getByRole('combobox');
const results = () => screen.getByRole('listbox', { name: 'Résultats' });

describe('palette de recherche', () => {
  it('cherche seulement dans les pages sans recherche de données', async () => {
    const { user } = renderPalette();

    await user.type(screen.getByRole('combobox', { name: 'Rechercher une page' }), 'impa');

    expect(within(results()).getAllByRole('option').map((option) => option.textContent)).toEqual(['Impayés']);
  });

  it('montre les résultats par catégorie, filtre par catégorie et ouvre la fiche au clavier', async () => {
    const search = vi.fn<DataSearch>(() => Promise.resolve(OUTCOME));
    const { user, onNavigate, container } = renderPalette(search);

    await user.type(screen.getByRole('combobox', { name: 'Rechercher dans l’espace' }), 'roux');

    expect(await within(results()).findByRole('group', { name: 'Locataires' })).toBeTruthy();
    expect(within(results()).queryByRole('group', { name: 'Biens' })).toBeNull();
    expect(within(within(results()).getByRole('group', { name: 'Dettes' })).getByRole('option').textContent).toContain('450 €');
    expect(search).toHaveBeenCalledTimes(1);
    expect(search).toHaveBeenCalledWith('roux');
    await expectNoA11yViolations(container);

    await user.click(screen.getByRole('button', { name: /^Dettes/ }));
    expect(within(results()).queryByRole('group', { name: 'Locataires' })).toBeNull();
    expect(document.activeElement).toBe(input());
    await user.keyboard('{Enter}');
    expect(onNavigate).toHaveBeenCalledWith('/locataires/t1');
  });

  it('demande deux caractères avant de chercher dans les données', async () => {
    const search = vi.fn<DataSearch>(() => Promise.resolve(OUTCOME));
    const { user } = renderPalette(search);

    await user.type(input(), 'r');

    expect(screen.getByText('Saisissez au moins 2 caractères pour chercher dans les données.')).toBeTruthy();
    expect(search).not.toHaveBeenCalled();
  });

  it('dit quelle catégorie est indisponible et garde les autres résultats', async () => {
    const { user } = renderPalette(() => Promise.resolve({ ...OUTCOME, failed: ['Dettes'] }));

    await user.type(input(), 'roux');

    expect(await screen.findByText('Recherche indisponible pour : Dettes.')).toBeTruthy();
    expect(within(results()).getByRole('group', { name: 'Locataires' })).toBeTruthy();
  });

  it('garde les pages quand toute la recherche dans les données échoue', async () => {
    const { user } = renderPalette(() => Promise.reject(new Error('panne')));

    await user.type(input(), 'impa');

    expect(await screen.findByText('La recherche dans les données a échoué : seules les pages sont proposées.')).toBeTruthy();
    expect(within(results()).getByRole('group', { name: 'Pages' })).toBeTruthy();
  });

  it('ignore une réponse arrivée après une frappe plus récente', async () => {
    let first: (outcome: SearchOutcome) => void = () => undefined;
    const search = vi.fn<DataSearch>((query) =>
      query === 'ro' ? new Promise<SearchOutcome>((resolve) => { first = resolve; }) : Promise.resolve({ groups: [{ id: 'biens', label: 'Biens', hits: [{ id: 'u1', label: 'Studio 4', href: '/biens/u1' }] }], failed: [] }),
    );
    const { user } = renderPalette(search);

    await user.type(input(), 'ro');
    await waitFor(() => { expect(search).toHaveBeenCalledWith('ro'); });
    await user.type(input(), 'ux');
    expect(await within(results()).findByRole('group', { name: 'Biens' })).toBeTruthy();
    first(OUTCOME);

    await new Promise((resolve) => setTimeout(resolve, 20));
    expect(within(results()).queryByRole('group', { name: 'Locataires' })).toBeNull();
  });
});
