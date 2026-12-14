import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../test/axe';
import { createTestSource, testAccountMenu, testBottomItems, testNavigation, testPages, testShell } from '../../test/fixtures';
import { TestLink, renderWithSource } from '../../test/render';
import { SpaceShell } from '../shell/SpaceShell';
import { ShellChromeProvider } from './context';
import type { ShellChrome } from './context';

const chrome: ShellChrome = {
  brand: 'eGuardImmo',
  spaceTag: 'Agence',
  createLabel: 'Nouveau',
  searchPrompt: 'Rechercher un bien ou une dette',
  searchScopes: [{ id: 'biens', label: 'Biens' }],
  counts: { lots: 9 },
};

function renderWorkbench() {
  const source = createTestSource();
  source.shell = () =>
    Promise.resolve({
      ...testShell,
      workspace: { ...testShell.workspace, subscription: { code: 'gold', name: 'Gold', status: 'active', trialEndsAt: null } },
    });
  const onNavigate = vi.fn();
  const view = renderWithSource(
    <ShellChromeProvider chrome={chrome}>
      <SpaceShell
        spaceLabel="Espace agence sous mandat"
        logoSrc="/logo.png"
        currentPath="/"
        linkComponent={TestLink}
        onNavigate={onNavigate}
        railStorageKey="eg-nav-atelier"
        navigation={testNavigation}
        bottomItems={testBottomItems}
        accountMenu={testAccountMenu}
        notifications={{ allHref: '/notifications', settingsHref: '/notifications/reglages' }}
        searchPages={testPages}
        search={() => Promise.resolve({ groups: [], failed: [] })}
        addMenu={[{ label: 'Création', items: [{ id: 'nouveau-bien', label: 'Nouveau bien', href: '/biens/nouveau' }] }]}
        helpMenu={[{ id: 'aide', label: "Centre d'aide", href: '/aide' }]}
        subscriptionHref="/compte/abonnement"
      >
        <h1>Contenu</h1>
      </SpaceShell>
    </ShellChromeProvider>,
    source,
  );
  return { ...view, onNavigate };
}

afterEach(() => {
  window.localStorage.clear();
  delete document.documentElement.dataset.theme;
});

describe('coquille atelier', () => {
  it('montre la marque, le menu agence et compte, la formule et les compteurs injectés', async () => {
    const { container } = renderWorkbench();
    const banner = screen.getByRole('banner');
    expect(within(banner).getByRole('link', { name: 'eGuardImmo, accueil' })).toBeTruthy();
    expect(within(banner).getByText('Agence')).toBeTruthy();
    const account = await within(banner).findByRole('button', { name: 'Compte, espace de travail Espace test' });
    expect(account.textContent).toContain('Awa Diallo · Admin');
    expect(within(banner).getByRole('link', { name: 'Formule Gold, changer de formule' }).textContent).toContain('Changer');
    const side = screen.getByRole('navigation', { name: 'Navigation principale' });
    expect(within(side).getByRole('link', { name: /Biens\s*9/ })).toBeTruthy();
    expect(screen.getByRole('main').className).toContain('[--table-sticky-top:3.75rem]');
    expect(screen.queryByRole('button', { name: /Export/ })).toBeNull();
    await expectNoA11yViolations(container);
  });

  it('propose « Nouveau » et navigue', async () => {
    const { onNavigate } = renderWorkbench();
    await userEvent.click(screen.getByRole('button', { name: 'Nouveau' }));
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Nouveau bien' }));
    expect(onNavigate).toHaveBeenCalledWith('/biens/nouveau');
  });

  it('ouvre la recherche limitée à la portée choisie', async () => {
    renderWorkbench();
    await userEvent.click(screen.getByRole('button', { name: 'Choisir où chercher' }));
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Biens' }));
    const dialog = await screen.findByRole('dialog', { name: 'Recherche' });
    expect(within(dialog).getByRole('button', { name: /^Biens/ }).getAttribute('aria-pressed')).toBe('true');
    expect(within(dialog).getByText('Saisissez au moins 2 caractères pour chercher dans Biens.')).toBeTruthy();
  });

  it('réduit le menu latéral et retient le choix', async () => {
    renderWorkbench();
    await userEvent.click(screen.getByRole('button', { name: 'Réduire le menu' }));
    expect(screen.getByRole('button', { name: 'Déplier le menu' })).toBeTruthy();
    expect(window.localStorage.getItem('eg-nav-atelier')).toBe('collapsed');
  });
});
