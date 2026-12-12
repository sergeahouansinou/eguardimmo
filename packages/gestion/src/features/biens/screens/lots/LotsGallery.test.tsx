import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../../test/axe';
import { createDemoBiensSource } from '../../demo/store';
import { lotsSchema } from '../../schemas/lots';
import type { BiensSource } from '../../source';
import { renderBiens } from '../../testing/harness';
import { LotsScreen } from './LotsScreen';

const COVER = 'https://api.test/api/v1/org/o1/units/apt-a1/photos/p1/file';

async function withPhotos(): Promise<BiensSource> {
  const base = createDemoBiensSource({ latencyMs: 0 });
  const data = lotsSchema.parse(await base.lots());
  const items = data.items.map((lot) => (lot.id === 'apt-a1' ? { ...lot, photoCount: 3, coverUrl: COVER } : lot));
  return new Proxy(base, {
    get: (target, key, receiver): unknown => (key === 'lots' ? () => Promise.resolve({ ...data, items }) : Reflect.get(target, key, receiver)),
  });
}

async function gallery(source?: BiensSource) {
  const view = renderBiens(<LotsScreen />, source ? { source } : {});
  await screen.findByRole('table', { name: 'Liste des lots' });
  await userEvent.click(screen.getByRole('radio', { name: 'Galerie' }));
  return view;
}

describe('galerie des lots', () => {
  it('remplace le tableau par des cartes avec la photo de couverture et le nombre de photos', async () => {
    const { container } = await gallery(await withPhotos());
    expect(screen.queryByRole('table', { name: 'Liste des lots' })).toBeNull();
    const list = screen.getByRole('list', { name: 'Galerie des lots' });
    const cards = within(list).getAllByRole('listitem');
    expect(cards).toHaveLength(14);
    const card = cards.find((item) => within(item).queryByRole('link', { name: /Apt A1/ }) !== null);
    if (!card) throw new Error('Carte Apt A1 absente');
    const image = within(card).getByRole('img', { name: 'Couverture de Apt A1' });
    expect(image.getAttribute('src')).toBe(COVER);
    expect(image.getAttribute('crossorigin')).toBe('use-credentials');
    expect(card.textContent).toContain('3 photos');
    expect(within(card).getByRole('link', { name: /Apt A1/ }).getAttribute('href')).toBe('/biens/apt-a1');
    await expectNoA11yViolations(container);
  });

  it('affiche un pictogramme annoncé « Aucune photo » pour un lot sans photo', async () => {
    await gallery();
    const list = screen.getByRole('list', { name: 'Galerie des lots' });
    expect(within(list).queryAllByRole('img')).toHaveLength(0);
    expect(within(list).getAllByText(/Aucune photo pour/)).toHaveLength(14);
    expect(within(list).getAllByText('0')).not.toHaveLength(0);
  });

  it('applique la recherche à la galerie puis revient au tableau', async () => {
    await gallery();
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher un lot' }), 'Adjovi');
    expect(within(screen.getByRole('list', { name: 'Galerie des lots' })).getAllByRole('listitem')).toHaveLength(1);
    await userEvent.click(screen.getByRole('radio', { name: 'Liste' }));
    expect(await screen.findByRole('table', { name: 'Liste des lots' })).toBeTruthy();
  });

  it('garde l’état vide quand aucun lot ne correspond', async () => {
    await gallery();
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher un lot' }), 'zzzz');
    expect(await screen.findByText('Aucun lot ne correspond')).toBeTruthy();
    expect(screen.queryByRole('list', { name: 'Galerie des lots' })).toBeNull();
  });
});
