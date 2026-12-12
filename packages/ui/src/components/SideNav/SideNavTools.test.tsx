import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Building2, House, Settings, Users } from 'lucide-react';
import type { ComponentProps } from 'react';
import { describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { SideNav } from './SideNav';
import type { NavSection } from './types';

const sections: NavSection[] = [
  {
    id: 'principal',
    label: 'Principal',
    entries: [
      { id: 'accueil', label: 'Accueil', href: '/', icon: House },
      {
        id: 'biens',
        label: 'Biens',
        href: '/biens',
        icon: Building2,
        children: [
          { id: 'lots', label: 'Lots', href: '/biens' },
          { id: 'immeubles', label: 'Immeubles', href: '/biens/immeubles' },
        ],
      },
      { id: 'locataires', label: 'Locataires', href: '/locataires', icon: Users, count: 10 },
    ],
  },
];
const footer = [{ id: 'reglages', label: 'Réglages', href: '/reglages', icon: Settings }];

const visited: string[] = [];
function SpyLink({ href, children, onClick, ...props }: ComponentProps<'a'> & { href: string }) {
  return (
    <a
      href={href}
      {...props}
      onClick={(event) => {
        event.preventDefault();
        visited.push(href);
        onClick?.(event);
      }}
    >
      {children}
    </a>
  );
}

const filterBox = () => screen.getByRole<HTMLInputElement>('searchbox', { name: 'Aller à un menu' });

describe('filtre du menu', () => {
  it('trouve une sous-page sans tenir compte des accents et rappelle son groupe', async () => {
    render(<SideNav label="Navigation" sections={sections} footer={footer} currentPath="/" filterable />);

    await userEvent.type(filterBox(), 'imme');

    const results = screen.getByRole('list', { name: 'Menus trouvés' });
    expect(within(results).getAllByRole('link').map((link) => link.textContent)).toEqual(['ImmeublesPrincipal · Biens']);
    expect(screen.queryByRole('button', { name: 'Principal' })).toBeNull();

    await userEvent.clear(filterBox());
    await userEvent.type(filterBox(), 'reglages');
    expect(within(screen.getByRole('list', { name: 'Menus trouvés' })).getByRole('link', { name: 'Réglages' }).getAttribute('href')).toBe('/reglages');

    await userEvent.clear(filterBox());
    await userEvent.type(filterBox(), 'RÉGLAGES');
    expect(within(screen.getByRole('list', { name: 'Menus trouvés' })).getByRole('link', { name: 'Réglages' })).toBeTruthy();
  });

  it('trouve toutes les sous-pages d’un menu par le nom de ce menu', async () => {
    render(<SideNav label="Navigation" sections={sections} currentPath="/" filterable />);

    await userEvent.type(filterBox(), 'biens');

    expect(within(screen.getByRole('list', { name: 'Menus trouvés' })).getAllByRole('link').map((link) => link.getAttribute('href'))).toEqual(['/biens', '/biens/immeubles']);
  });

  it('dit qu’aucun menu ne correspond et revient au menu complet avec Échap', async () => {
    render(<SideNav label="Navigation" sections={sections} currentPath="/" filterable />);

    await userEvent.type(filterBox(), 'zzz');
    expect(screen.getByRole('status').textContent).toBe('Aucun menu ne correspond.');

    await userEvent.keyboard('{Escape}');
    expect(filterBox().value).toBe('');
    expect(screen.getByRole('button', { name: 'Principal' })).toBeTruthy();
  });

  it('ouvre le premier menu trouvé avec Entrée puis vide le filtre', async () => {
    visited.length = 0;
    render(<SideNav label="Navigation" sections={sections} currentPath="/" filterable linkComponent={SpyLink} />);

    await userEvent.type(filterBox(), 'loca{Enter}');

    expect(visited).toEqual(['/locataires']);
    expect(filterBox().value).toBe('');
  });

  it('place le curseur dans le filtre avec la touche /, sauf pendant une saisie ailleurs', async () => {
    render(
      <>
        <input aria-label="Autre champ" placeholder="Nom" />
        <SideNav label="Navigation" sections={sections} currentPath="/" filterable />
      </>,
    );

    await userEvent.keyboard('/');
    expect(document.activeElement).toBe(filterBox());
    expect(filterBox().value).toBe('');

    await userEvent.click(screen.getByRole('textbox', { name: 'Autre champ' }));
    await userEvent.keyboard('/');
    expect(screen.getByRole<HTMLInputElement>('textbox', { name: 'Autre champ' }).value).toBe('/');
  });

  it('n’affiche pas de filtre sans la propriété filterable', () => {
    render(<SideNav label="Navigation" sections={sections} currentPath="/" />);
    expect(screen.queryByRole('searchbox')).toBeNull();
  });
});

describe('groupe replié', () => {
  it('résume ce qu’il reste à traiter, sinon le nombre de menus', async () => {
    const calme: NavSection = { id: 'outils', label: 'Outils', entries: [{ id: 'aide', label: 'Aide', href: '/aide', icon: Settings }, { id: 'banque', label: 'Banque', href: '/banque', icon: Settings }] };
    render(<SideNav label="Navigation" sections={[...sections, calme]} currentPath="/" />);

    await userEvent.click(screen.getByRole('button', { name: 'Principal' }));
    await userEvent.click(screen.getByRole('button', { name: 'Outils' }));

    expect(screen.getByRole('button', { name: /^Principal/ }).textContent).toBe('Principal10 à traiter');
    expect(screen.getByRole('button', { name: /^Outils/ }).textContent).toBe('Outils2 menus');
  });
});

describe('menus épinglés', () => {
  it('liste les épingles en tête, dans l’ordre choisi, avec l’icône du parent', () => {
    render(<SideNav label="Navigation" sections={sections} currentPath="/biens/immeubles" pinned={['locataires', 'immeubles', 'inconnu']} onPinnedChange={vi.fn()} />);

    const group = screen.getByRole('button', { name: 'Épinglés' }).parentElement;
    if (!group) throw new Error('Groupe des épingles absent');
    const links = within(group).getAllByRole('link');
    expect(links.map((link) => link.textContent)).toEqual(['Locataires', 'Immeubles']);
    expect(links[1]?.getAttribute('aria-current')).toBe('page');
    expect(links[1]?.querySelector('svg')).not.toBeNull();
    const groups = screen.getAllByRole('button', { name: /Épinglés|Principal/ }).map((button) => button.textContent);
    expect(groups).toEqual(['Épinglés', 'Principal']);
  });

  it('épingle un menu et une sous-page, et retire une épingle', async () => {
    const onPinnedChange = vi.fn<(ids: string[]) => void>();
    render(<SideNav label="Navigation" sections={sections} currentPath="/biens" pinned={['immeubles']} onPinnedChange={onPinnedChange} />);

    await userEvent.click(screen.getByRole('button', { name: 'Épingler Locataires' }));
    expect(onPinnedChange).toHaveBeenLastCalledWith(['immeubles', 'locataires']);

    await userEvent.click(screen.getByRole('button', { name: 'Épingler Lots' }));
    expect(onPinnedChange).toHaveBeenLastCalledWith(['immeubles', 'lots']);

    const [inGroup] = screen.getAllByRole('button', { name: 'Retirer Immeubles des épinglés' });
    if (!inGroup) throw new Error('Bouton de retrait absent');
    expect(inGroup.getAttribute('aria-pressed')).toBe('true');
    await userEvent.click(inGroup);
    expect(onPinnedChange).toHaveBeenLastCalledWith([]);
  });

  it('n’affiche ni groupe ni bouton d’épingle sans gestionnaire', () => {
    render(<SideNav label="Navigation" sections={sections} currentPath="/" pinned={['locataires']} />);
    expect(screen.queryByRole('button', { name: /Épingler/ })).toBeNull();
    expect(screen.getByRole('button', { name: 'Épinglés' })).toBeTruthy();
  });

  it('garde les épingles en tête du menu replié', () => {
    render(<SideNav label="Navigation" sections={sections} currentPath="/" pinned={['immeubles']} onPinnedChange={vi.fn()} collapsed />);
    const [first] = screen.getAllByRole('list');
    if (!first) throw new Error('Aucune liste dans le menu replié');
    expect(first.getAttribute('aria-label')).toBe('Épinglés');
    expect(within(first).getByRole('link', { name: 'Immeubles' }).getAttribute('href')).toBe('/biens/immeubles');
  });

  it('n’a aucune violation axe avec filtre et épingles', async () => {
    const { container } = render(<SideNav label="Navigation" sections={sections} footer={footer} currentPath="/" filterable pinned={['immeubles']} onPinnedChange={vi.fn()} />);
    await expectNoA11yViolations(container);
  });
});
