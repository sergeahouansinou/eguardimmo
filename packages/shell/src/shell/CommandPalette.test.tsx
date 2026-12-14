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

const ACTIONS = [
  { id: 'paiement', label: 'Enregistrer un paiement', detail: 'Ouvre la saisie d’un encaissement', href: '/finances/encaissements/nouveau', keywords: ['encaissement', 'loyer'] },
  { id: 'relance', label: 'Envoyer une relance', href: '/finances/impayes', keywords: ['relancer', 'dette'] },
];

const withActions = (search: DataSearch): DataSearch => Object.assign(search, { quickActions: ACTIONS });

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

    expect(await within(results()).findByRole('group', { name: 'Meilleur résultat' })).toBeTruthy();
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
    expect(within(results()).getByRole('group', { name: 'Meilleur résultat' })).toBeTruthy();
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

  it('propose les actions rapides sans saisie, les filtre par libellé ou mot-clé et ouvre leur écran', async () => {
    const search = withActions(vi.fn<DataSearch>(() => Promise.resolve(OUTCOME)));
    const { user, onNavigate } = renderPalette(search);

    const actions = within(results()).getByRole('group', { name: 'Actions rapides' });
    expect(within(actions).getAllByRole('option').map((option) => option.textContent)).toEqual([
      'Enregistrer un paiementOuvre la saisie d’un encaissement',
      'Envoyer une relance',
    ]);

    await user.type(input(), 'encaiss');
    expect(within(within(results()).getByRole('group', { name: 'Actions rapides' })).getAllByRole('option')).toHaveLength(1);

    await user.click(within(results()).getByRole('option', { name: /Enregistrer un paiement/ }));
    expect(onNavigate).toHaveBeenCalledWith('/finances/encaissements/nouveau');
  });

  it('n’affiche pas d’action rapide qui ne correspond pas à la saisie ni sans configuration', async () => {
    const { user, unmount } = renderPalette(withActions(vi.fn<DataSearch>(() => Promise.resolve(OUTCOME))));

    await user.type(input(), 'roux');
    expect(await within(results()).findByRole('group', { name: 'Meilleur résultat' })).toBeTruthy();
    expect(within(results()).queryByRole('group', { name: 'Actions rapides' })).toBeNull();
    unmount();

    renderPalette(() => Promise.resolve(OUTCOME));
    expect(screen.queryByRole('group', { name: 'Actions rapides' })).toBeNull();
  });

  it('met le meilleur résultat en tête, selon la correspondance du libellé, et l’ouvre avec Entrée', async () => {
    const search = vi.fn<DataSearch>(() => Promise.resolve({
      groups: [
        { id: 'dettes', label: 'Dettes', hits: [{ id: 'd1', label: 'Dette d’Anaïs Roux', href: '/locataires/t1' }] },
        { id: 'mandants', label: 'Mandants', hits: [{ id: 'm1', label: 'Roux Immobilier', detail: 'Mandant · 2 mandats', href: '/mandants/m1' }] },
      ],
      failed: [],
    }));
    const { user, onNavigate } = renderPalette(search);

    await user.type(input(), 'roux');

    const best = await within(results()).findByRole('group', { name: 'Meilleur résultat' });
    expect(within(best).getAllByRole('option').map((option) => option.textContent)).toEqual(['Roux ImmobilierMandant · 2 mandatsEntrée']);
    expect(within(results()).getAllByRole('group')[0]).toBe(best);
    expect(input().getAttribute('aria-activedescendant')).toBe(within(best).getByRole('option').id);

    await user.keyboard('{Enter}');
    expect(onNavigate).toHaveBeenCalledWith('/mandants/m1');
  });

  it('ne désigne pas de meilleur résultat quand aucun libellé ne correspond ou hors de « Partout »', async () => {
    const { user } = renderPalette(() => Promise.resolve({
      groups: [{ id: 'baux', label: 'Baux', hits: [{ id: 'b1', label: 'Bail BL-2026-97008', detail: 'Patrick Pelletier', href: '/baux/b1' }] }],
      failed: [],
    }));

    await user.type(input(), 'Pelletier');

    expect(await within(results()).findByRole('group', { name: 'Baux' })).toBeTruthy();
    expect(within(results()).queryByRole('group', { name: 'Meilleur résultat' })).toBeNull();
  });

  it('change de catégorie avec Tab et Maj+Tab, en bouclant sur « Partout »', async () => {
    const { user } = renderPalette(() => Promise.resolve(OUTCOME));
    await user.type(input(), 'roux');
    expect(await within(results()).findByRole('group', { name: 'Meilleur résultat' })).toBeTruthy();
    const pressed = () => screen.getAllByRole('button', { pressed: true }).map((button) => button.textContent);

    expect(pressed()).toEqual(['Partout']);
    await user.tab();
    expect(pressed()).toEqual(['Locataires1']);
    expect(within(results()).queryByRole('group', { name: 'Dettes' })).toBeNull();
    await user.tab();
    expect(pressed()).toEqual(['Dettes1']);
    await user.tab();
    expect(pressed()).toEqual(['Partout']);
    await user.tab({ shift: true });
    expect(pressed()).toEqual(['Dettes1']);
    expect(document.activeElement).toBe(input());
  });

  it('rappelle les raccourcis, et Tab seulement quand des catégories sont proposées', async () => {
    const first = renderPalette();
    expect(screen.getByText('naviguer')).toBeTruthy();
    expect(screen.getByText('ouvrir')).toBeTruthy();
    expect(screen.getByText('fermer')).toBeTruthy();
    expect(screen.queryByText('changer de catégorie')).toBeNull();
    first.unmount();

    const { user } = renderPalette(() => Promise.resolve(OUTCOME));
    await user.type(input(), 'roux');
    expect(await screen.findByText('changer de catégorie')).toBeTruthy();
  });

  it('n’affiche le meilleur résultat qu’une fois, surligne la saisie et place les actions contextuelles après le premier groupe', async () => {
    const { user, onNavigate } = renderPalette(withActions(vi.fn<DataSearch>(() => Promise.resolve({
      groups: [
        { id: 'locataires', label: 'Locataires', hits: [{ id: 't1', label: 'Anaïs Roux', href: '/locataires/t1' }] },
        { id: 'dettes', label: 'Dettes', hits: [{ id: 'd1', label: 'Dette d’Anaïs Roux', href: '/dettes/d1' }] },
        { id: 'ecritures', label: 'Grand livre', chip: { label: 'Écritures', count: 3 }, hits: [{ id: 'e1', label: '411 · Anaïs Roux', image: '/photo', href: '/grand-livre' }] },
      ],
      failed: [],
      actions: [{ id: 'pour-t1', label: 'Enregistrer un paiement pour Anaïs Roux', href: '/saisie?bail=b1' }],
    }))));

    await user.type(input(), 'anais');

    expect(await within(results()).findByRole('group', { name: 'Meilleur résultat' })).toBeTruthy();
    expect(within(results()).getAllByRole('group').map((group) => group.getAttribute('aria-label'))).toEqual(['Meilleur résultat', 'Dettes', 'Actions rapides', 'Grand livre']);
    expect(within(results()).getAllByRole('option').filter((option) => option.textContent.startsWith('Anaïs Roux'))).toHaveLength(1);
    expect(results().querySelector('mark')?.textContent).toBe('Anaïs');
    expect(screen.getByRole('button', { name: /Écritures/ }).textContent).toBe('Écritures3');
    expect(screen.getByRole('button', { name: /Locataires/ }).textContent).toBe('Locataires1');

    await user.click(within(results()).getByRole('option', { name: /Enregistrer un paiement pour/ }));
    expect(onNavigate).toHaveBeenCalledWith('/saisie?bail=b1');
  });

  it('remplace la mention de pied par le périmètre réellement cherché', async () => {
    renderPalette(Object.assign(() => Promise.resolve(OUTCOME), { summary: () => Promise.resolve('Recherche dans 14 biens') }));

    expect(await screen.findByText('Recherche dans 14 biens')).toBeTruthy();
  });
});
