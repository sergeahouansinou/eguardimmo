import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Banknote, BookOpen, House, ListTree, Users } from 'lucide-react';
import { describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { SideNav } from './SideNav';
import type { SideNavProps } from './SideNav';
import type { NavSection } from './types';

const sections: NavSection[] = [
  { id: 'accueil', label: 'Accueil', headless: true, entries: [{ id: 'accueil', label: 'Accueil', href: '/', icon: House }] },
  { id: 'gestion', label: 'Gestion', entries: [{ id: 'locataires', label: 'Locataires', href: '/locataires', icon: Users }] },
  {
    id: 'finances',
    label: 'Finances',
    entries: [{ id: 'impayes', label: 'Impayés et dettes', href: '/finances/impayes', icon: Banknote, count: 3, countTone: 'alert' }],
  },
  {
    id: 'comptabilite',
    label: 'Comptabilité',
    entries: [
      { id: 'grand-livre', label: 'Grand livre', href: '/compta/grand-livre', icon: BookOpen },
      { id: 'plan', label: 'Plan comptable', href: '/compta', icon: ListTree, exact: true },
    ],
  },
  { id: 'organisation', label: 'Organisation', pinnable: false, entries: [{ id: 'equipe', label: 'Équipe', href: '/equipe', icon: Users }] },
];

function renderNav(props: Partial<SideNavProps> = {}) {
  return render(<SideNav label="Navigation" sections={sections} currentPath="/locataires" appearance="workbench" {...props} />);
}

describe('SideNav, apparence atelier', () => {
  it('ouvre seulement le groupe de la page en cours et résume les autres', async () => {
    const { container } = renderNav();
    expect(screen.getByRole('link', { name: 'Accueil' })).toBeTruthy();
    expect(screen.queryByRole('button', { name: 'Accueil' })).toBeNull();
    expect(screen.getByRole('link', { name: 'Locataires' })).toBeTruthy();
    expect(screen.queryByRole('link', { name: /Impayés/ })).toBeNull();
    expect(screen.getByRole('button', { name: /Finances\s*3 à traiter/ })).toBeTruthy();
    expect(screen.getByRole('button', { name: /Comptabilité\s*2/ })).toBeTruthy();
    await expectNoA11yViolations(container);
  });

  it('déplie un groupe et affiche son compteur en alerte', async () => {
    renderNav();
    await userEvent.click(screen.getByRole('button', { name: /Finances/ }));
    const link = screen.getByRole('link', { name: /Impayés et dettes\s*3/ });
    expect(within(link).getByText('3').className).toContain('bg-danger-solid');
  });

  it('suit la page en cours quand elle change', () => {
    const view = renderNav();
    view.rerender(<SideNav label="Navigation" sections={sections} currentPath="/finances/impayes" appearance="workbench" />);
    expect(screen.getByRole('link', { name: /Impayés/ }).getAttribute('aria-current')).toBe('page');
  });

  it('ne garde pas une entrée exacte active sur ses sous-pages', () => {
    renderNav({ currentPath: '/compta/grand-livre' });
    expect(screen.getByRole('link', { name: 'Grand livre' }).getAttribute('aria-current')).toBe('page');
    expect(screen.getByRole('link', { name: 'Plan comptable' }).getAttribute('aria-current')).toBeNull();
  });

  it('ne propose pas d’épingler une section non épinglable', () => {
    renderNav({ currentPath: '/equipe', onPinnedChange: vi.fn() });
    expect(screen.getByRole('link', { name: 'Équipe' })).toBeTruthy();
    expect(screen.queryByRole('button', { name: 'Épingler Équipe' })).toBeNull();
  });

  it('réduit puis déplie le menu', async () => {
    const onCollapsedChange = vi.fn();
    const view = renderNav({ onCollapsedChange });
    await userEvent.click(screen.getByRole('button', { name: 'Réduire le menu' }));
    expect(onCollapsedChange).toHaveBeenLastCalledWith(true);
    view.rerender(<SideNav label="Navigation" sections={sections} currentPath="/locataires" appearance="workbench" collapsed onCollapsedChange={onCollapsedChange} />);
    await userEvent.click(screen.getByRole('button', { name: 'Déplier le menu' }));
    expect(onCollapsedChange).toHaveBeenLastCalledWith(false);
  });
});
