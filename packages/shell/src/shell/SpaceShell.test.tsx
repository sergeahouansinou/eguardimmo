import { ApiError } from '@eguardimmo/api';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import type { ComponentProps } from 'react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../test/axe';
import {
  createTestSource,
  testAccountMenu,
  testBottomItems,
  testNavigation,
  testPages,
  testShell,
} from '../../test/fixtures';
import { TestLink, renderWithSource } from '../../test/render';
import { ShellSourceProvider } from '../data/source';
import { OrganizationGate } from '../session/OrganizationGate';
import { filterPages } from './CommandPalette';
import { SpaceShell } from './SpaceShell';
import type { SpaceShellProps } from './SpaceShell';

type Overrides = Partial<Omit<SpaceShellProps, 'children'>>;

function renderShell(overrides: Overrides = {}, currentPath = '/') {
  const onNavigate = vi.fn();
  const props: ComponentProps<typeof SpaceShell> = {
    spaceLabel: 'Espace démo',
    logoSrc: '/logo.png',
    currentPath,
    linkComponent: TestLink,
    onNavigate,
    railStorageKey: 'eg-nav-test',
    navigation: testNavigation,
    bottomItems: testBottomItems,
    accountMenu: testAccountMenu,
    notifications: { allHref: '/notifications', settingsHref: '/notifications/reglages' },
    searchPages: testPages,
    addMenu: [{ label: 'Création', items: [{ id: 'nouveau-bien', label: 'Nouveau bien', href: '/biens/nouveau' }] }],
    helpMenu: [
      { id: 'aide', label: "Centre d'aide", href: '/aide' },
      { id: 'raccourcis', label: 'Raccourcis clavier', href: '/aide/raccourcis', shortcut: '?', separatorBefore: true },
    ],
    ...overrides,
    children: <h1>Contenu</h1>,
  };
  const view = renderWithSource(<SpaceShell {...props} />, createTestSource());
  return { ...view, onNavigate };
}

afterEach(() => {
  window.localStorage.clear();
  delete document.documentElement.dataset.theme;
});

describe('SpaceShell', () => {
  it('affiche la navigation fournie avec les compteurs du compte', async () => {
    renderShell();
    const side = screen.getByRole('navigation', { name: 'Navigation principale' });
    expect(within(side).getByRole('link', { name: 'Accueil' }).getAttribute('aria-current')).toBe('page');
    expect(await within(side).findByRole('link', { name: /Biens\s*4/ })).toBeTruthy();
    expect(screen.getByText('Espace démo')).toBeTruthy();
  });

  it('cale les en-têtes de tableau fixés sous la barre du haut', () => {
    renderShell();
    expect(screen.getByRole('main').className).toContain('[--table-sticky-top:3.5rem]');
    expect(screen.getByRole('banner').className).toContain('h-14');
  });

  it('accepte une navigation statique', () => {
    renderShell({ navigation: testNavigation() });
    expect(screen.getByRole('link', { name: 'Impayés' })).toBeTruthy();
  });

  it('épingle un menu dans la barre latérale et le retrouve au rendu suivant', async () => {
    const first = renderShell();
    await userEvent.click(screen.getByRole('button', { name: 'Épingler Impayés' }));
    expect(window.localStorage.getItem('eg-nav-test:epingles')).toBe('["impayes"]');
    expect(screen.getByRole('button', { name: 'Épinglés' })).toBeTruthy();
    first.unmount();

    renderShell();
    const side = screen.getByRole('navigation', { name: 'Navigation principale' });
    const group = within(side).getByRole('button', { name: 'Épinglés' }).parentElement;
    if (!group) throw new Error('Groupe des épingles absent');
    expect(within(group).getByRole('link', { name: 'Impayés' }).getAttribute('href')).toBe('/impayes');
  });

  it('propose le filtre du menu dans la barre latérale', async () => {
    renderShell();
    await userEvent.type(screen.getByRole('searchbox', { name: 'Aller à un menu' }), 'impa');
    expect(within(screen.getByRole('list', { name: 'Menus trouvés' })).getByRole('link', { name: /Impayés/ })).toBeTruthy();
  });

  it('replie la barre latérale et mémorise le choix sous la clé de l’application', async () => {
    renderShell();
    await userEvent.click(screen.getByRole('button', { name: 'Replier la barre latérale' }));
    expect(window.localStorage.getItem('eg-nav-test')).toBe('collapsed');
    expect(screen.getByRole('button', { name: 'Déplier la barre latérale' })).toBeTruthy();
  });

  it('ouvre la recherche avec ⌘K et navigue vers la page choisie', async () => {
    const { onNavigate } = renderShell({ searchPlaceholder: 'Rechercher, ex. : Impayés' });
    await userEvent.keyboard('{Meta>}k{/Meta}');
    const input = await screen.findByRole('combobox', { name: 'Rechercher une page' });
    expect(document.activeElement).toBe(input);
    expect(input.getAttribute('placeholder')).toBe('Rechercher, ex. : Impayés');
    await userEvent.type(input, 'impay');
    expect(screen.getAllByRole('option').map((option) => option.textContent)).toEqual(['Impayés']);
    await userEvent.keyboard('{Enter}');
    expect(onNavigate).toHaveBeenCalledWith('/impayes');
    expect(screen.queryByRole('dialog', { name: 'Recherche' })).toBeNull();
  });

  it('crée depuis le menu Ajouter et ouvre le menu Aide', async () => {
    const { onNavigate } = renderShell();
    await userEvent.click(screen.getByRole('button', { name: 'Ajouter' }));
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Nouveau bien' }));
    expect(onNavigate).toHaveBeenCalledWith('/biens/nouveau');
    await userEvent.click(screen.getByRole('button', { name: 'Aide' }));
    await userEvent.click(await screen.findByRole('menuitem', { name: /Raccourcis clavier/ }));
    expect(onNavigate).toHaveBeenCalledWith('/aide/raccourcis');
  });

  it('masque Ajouter et Aide quand aucun menu n’est fourni', () => {
    renderShell({ addMenu: [], helpMenu: [] });
    expect(screen.queryByRole('button', { name: 'Ajouter' })).toBeNull();
    expect(screen.queryByRole('button', { name: 'Aide' })).toBeNull();
  });

  it('marque toutes les notifications comme lues', async () => {
    renderShell();
    await userEvent.click(await screen.findByRole('button', { name: 'Notifications, 1 non lues' }));
    const panel = await screen.findByRole('dialog', { name: 'Notifications' });
    expect(within(panel).getAllByText('Non lue')).toHaveLength(1);
    expect(within(panel).getByRole('link', { name: 'Voir toutes les notifications' }).getAttribute('href')).toBe('/notifications');
    await userEvent.click(within(panel).getByRole('button', { name: 'Tout marquer comme lu' }));
    await waitFor(() => { expect(within(panel).queryAllByText('Non lue')).toHaveLength(0); });
  });

  it('masque le bouton de réglages des notifications sans lien configuré', async () => {
    renderShell({ notifications: { allHref: '/notifications' } });
    await userEvent.click(await screen.findByRole('button', { name: 'Notifications, 1 non lues' }));
    const panel = await screen.findByRole('dialog', { name: 'Notifications' });
    expect(within(panel).queryByRole('button', { name: 'Réglages des notifications' })).toBeNull();
  });

  it('propose « Changer d’espace » seulement s’il est configuré', async () => {
    const { unmount } = renderShell({ accountMenu: { ...testAccountMenu, switchSpace: { href: '/choix-du-profil' } } });
    await userEvent.click(await screen.findByRole('button', { name: 'Compte, espace de travail Espace test' }));
    expect(await screen.findByRole('menuitem', { name: "Changer d'espace" })).toBeTruthy();
    unmount();
    renderShell();
    await userEvent.click(await screen.findByRole('button', { name: 'Compte, espace de travail Espace test' }));
    const menu = await screen.findByRole('menu');
    expect(within(menu).queryByRole('menuitem', { name: "Changer d'espace" })).toBeNull();
    expect(within(menu).getByRole('menuitem', { name: /Mon compte/ })).toBeTruthy();
  });

  it('navigue depuis le menu du compte et se déconnecte', async () => {
    const { onNavigate } = renderShell();
    await userEvent.click(await screen.findByRole('button', { name: 'Compte, espace de travail Espace test' }));
    const menu = await screen.findByRole('menu');
    expect(menu.textContent).toContain('awa.diallo@example.com');
    expect(within(menu).getByText('Admin')).toBeTruthy();
    await userEvent.click(within(menu).getByRole('menuitem', { name: 'Se déconnecter' }));
    expect(onNavigate).toHaveBeenCalledWith('/deconnexion');
  });

  it('rend de vrais liens pour les adresses d’une autre application, sans passer par onNavigate', async () => {
    const { onNavigate } = renderShell({
      accountMenu: {
        ...testAccountMenu,
        switchSpace: { href: 'http://localhost:3040/profils' },
        signOut: { href: 'http://localhost:3040/deconnecte' },
      },
    });
    await userEvent.click(await screen.findByRole('button', { name: 'Compte, espace de travail Espace test' }));
    const menu = await screen.findByRole('menu');
    const switchSpace = within(menu).getByRole('menuitem', { name: "Changer d'espace" });
    const signOut = within(menu).getByRole('menuitem', { name: 'Se déconnecter' });
    expect(switchSpace.tagName).toBe('A');
    expect(switchSpace.getAttribute('href')).toBe('http://localhost:3040/profils');
    expect(signOut.tagName).toBe('A');
    expect(signOut.getAttribute('href')).toBe('http://localhost:3040/deconnecte');
    expect(onNavigate).not.toHaveBeenCalled();
    await expectNoA11yViolations(menu);
  });

  it('change l’apparence depuis le menu du compte', async () => {
    renderShell();
    await userEvent.click(await screen.findByRole('button', { name: 'Compte, espace de travail Espace test' }));
    const menu = await screen.findByRole('menu');
    await userEvent.click(within(menu).getByRole('menuitemradio', { name: 'Sombre' }));
    expect(document.documentElement.dataset.theme).toBe('dark');
    expect(window.localStorage.getItem('eg-theme')).toBe('dark');
  });

  it('ouvre la feuille « Plus » sans les entrées de la barre mobile', async () => {
    renderShell();
    await userEvent.click(screen.getByRole('button', { name: 'Plus' }));
    const sheet = await screen.findByRole('dialog', { name: 'Plus' });
    expect(within(sheet).getByRole('link', { name: 'Impayés' })).toBeTruthy();
    expect(within(sheet).getByRole('link', { name: 'Réglages' })).toBeTruthy();
    expect(within(sheet).queryByRole('link', { name: 'Accueil' })).toBeNull();
    expect(within(sheet).queryByRole('link', { name: /Biens/ })).toBeNull();
  });

  it('n’a aucune violation axe', async () => {
    const { container } = renderShell({}, '/impayes');
    await screen.findByRole('button', { name: 'Notifications, 1 non lues' });
    await expectNoA11yViolations(container);
  });
});

describe('SpaceShell et la formule d’abonnement', () => {
  const withSubscription = (): ReturnType<typeof createTestSource> => {
    const source = createTestSource();
    const shell = { ...testShell, workspace: { ...testShell.workspace, subscription: { code: 'silver', name: 'Silver', status: 'active' as const, trialEndsAt: null } } };
    return { ...source, shell: () => Promise.resolve(shell) };
  };

  function renderWith(source: ReturnType<typeof createTestSource>, subscriptionHref?: string) {
    return renderWithSource(
      <SpaceShell
        spaceLabel="Espace démo"
        logoSrc="/logo.png"
        currentPath="/"
        linkComponent={TestLink}
        onNavigate={vi.fn()}
        railStorageKey="eg-nav-test"
        navigation={testNavigation}
        bottomItems={testBottomItems}
        accountMenu={testAccountMenu}
        notifications={{ allHref: '/notifications' }}
        searchPages={testPages}
        {...(subscriptionHref === undefined ? {} : { subscriptionHref })}
      >
        <h1>Contenu</h1>
      </SpaceShell>,
      source,
    );
  }

  it('affiche la formule dans la barre du haut avec un lien vers l’abonnement', async () => {
    renderWith(withSubscription(), '/compte/abonnement');
    const banner = screen.getByRole('banner');
    const link = await within(banner).findByRole('link', { name: /^Formule Silver/ });
    expect(link.getAttribute('href')).toBe('/compte/abonnement');
  });

  it('n’affiche rien sans lien d’abonnement configuré', async () => {
    renderWith(withSubscription());
    await screen.findByRole('button', { name: 'Compte, espace de travail Espace test' });
    expect(screen.queryByRole('link', { name: /^Formule/ })).toBeNull();
  });

  it('n’invente pas de formule quand le serveur n’en donne pas', async () => {
    renderWith(createTestSource(), '/compte/abonnement');
    await screen.findByRole('button', { name: 'Compte, espace de travail Espace test' });
    expect(screen.queryByRole('link', { name: /^Formule/ })).toBeNull();
  });
});

describe('SpaceShell avec un compte sans notification ni propriétaire', () => {
  function renderMinimal() {
    const source = createTestSource();
    const bare = { ...testShell, workspace: { name: 'Espace test', role: 'admin' }, counts: {}, notifications: [] };
    return renderWithSource(
      <SpaceShell
        spaceLabel="Espace démo"
        logoSrc="/logo.png"
        currentPath="/"
        linkComponent={TestLink}
        onNavigate={vi.fn()}
        railStorageKey="eg-nav-test"
        navigation={testNavigation}
        bottomItems={testBottomItems}
        accountMenu={{ ...testAccountMenu, switchSpace: { href: '/choix-du-profil' } }}
        notifications={{ allHref: '/notifications' }}
        searchPages={testPages}
      >
        <h1>Contenu</h1>
      </SpaceShell>,
      { ...source, shell: () => Promise.resolve(bare) },
    );
  }

  it('masque « Espace de … » quand le propriétaire n’est pas fourni', async () => {
    renderMinimal();
    await userEvent.click(await screen.findByRole('button', { name: 'Compte, espace de travail Espace test' }));
    const menu = await screen.findByRole('menu');
    expect(within(menu).getByRole('menuitem', { name: "Changer d'espace" })).toBeTruthy();
    expect(within(menu).queryByText(/Espace de /)).toBeNull();
  });

  it('dit « Aucune notification » quand la liste est vide', async () => {
    renderMinimal();
    await userEvent.click(await screen.findByRole('button', { name: 'Notifications' }));
    const panel = await screen.findByRole('dialog', { name: 'Notifications' });
    expect(within(panel).getByText('Aucune notification.')).toBeTruthy();
    expect(within(panel).getByRole('button', { name: 'Tout marquer comme lu' }).hasAttribute('disabled')).toBe(true);
  });
});

describe('SpaceShell quand le compte ne peut pas être chargé', () => {
  function renderFailing(error: Error) {
    const source = createTestSource();
    const shell = vi.fn(() => Promise.reject(error));
    const client = new QueryClient({ defaultOptions: { queries: { retry: 2, retryDelay: 0 } } });
    render(
      <QueryClientProvider client={client}>
        <ShellSourceProvider source={{ ...source, shell }}>
          <SpaceShell
            spaceLabel="Espace démo"
            logoSrc="/logo.png"
            currentPath="/"
            linkComponent={TestLink}
            onNavigate={vi.fn()}
            railStorageKey="eg-nav-test"
            navigation={testNavigation}
            bottomItems={testBottomItems}
            accountMenu={testAccountMenu}
            notifications={{ allHref: '/notifications' }}
            searchPages={testPages}
          >
            <h1>Contenu</h1>
          </SpaceShell>
        </ShellSourceProvider>
      </QueryClientProvider>,
    );
    return { shell };
  }

  it('remplace le contenu par un seul bandeau quand l’organisation exige la double authentification', async () => {
    const { shell } = renderFailing(new ApiError(403, 'two_factor_required', 'Double authentification requise.'));
    expect(await screen.findByText('Activez la double authentification')).toBeTruthy();
    const link = screen.getByRole('link', { name: /Activer la double authentification/ });
    expect(link.getAttribute('href')).toBe('http://localhost:3040/compte/securite/double-authentification');
    expect(link.getAttribute('target')).toBe('_blank');
    expect(screen.queryByRole('heading', { name: 'Contenu' })).toBeNull();
    expect(screen.queryByText('Le compte n’a pas pu être chargé')).toBeNull();
    expect(shell).toHaveBeenCalledTimes(1);
  });

  it('garde le contenu et l’alerte habituelle pour une autre panne, après les nouvelles tentatives', async () => {
    const { shell } = renderFailing(new ApiError(500, 'http_500', 'Erreur serveur.'));
    expect(await screen.findByText('Le compte n’a pas pu être chargé')).toBeTruthy();
    expect(screen.getByRole('heading', { name: 'Contenu' })).toBeTruthy();
    expect(screen.queryByText('Activez la double authentification')).toBeNull();
    expect(shell).toHaveBeenCalledTimes(3);
  });
});

describe('SpaceShell et le rappel de double authentification', () => {
  const NOW = new Date('2026-12-11T10:00:00Z');

  function renderWithTwoFactor(enabled: boolean) {
    const source = { ...createTestSource(), twoFactorEnabled: vi.fn(() => Promise.resolve(enabled)) };
    renderWithSource(
      <SpaceShell
        spaceLabel="Espace démo"
        logoSrc="/logo.png"
        currentPath="/"
        linkComponent={TestLink}
        onNavigate={vi.fn()}
        railStorageKey="eg-nav-test"
        navigation={testNavigation}
        bottomItems={testBottomItems}
        accountMenu={testAccountMenu}
        notifications={{ allHref: '/notifications' }}
        searchPages={testPages}
      >
        <h1>Contenu</h1>
      </SpaceShell>,
      source,
    );
  }

  afterEach(() => { vi.useRealTimers(); });

  it('propose d’activer la double authentification sans masquer le contenu', async () => {
    vi.useFakeTimers({ now: NOW, shouldAdvanceTime: true });
    renderWithTwoFactor(false);
    expect(await screen.findByText('Protégez votre compte')).toBeTruthy();
    expect(screen.getByRole('heading', { name: 'Contenu' })).toBeTruthy();
    expect(screen.getByRole('link', { name: /Activer la double authentification/ }).getAttribute('href'))
      .toBe('http://localhost:3040/compte/securite/double-authentification');
    expect(screen.getByRole('button', { name: 'Plus tard' })).toBeTruthy();
  });

  it('se retire avec « Plus tard » et mémorise la date du report', async () => {
    vi.useFakeTimers({ now: NOW, shouldAdvanceTime: true });
    renderWithTwoFactor(false);
    await userEvent.click(await screen.findByRole('button', { name: 'Plus tard' }));
    expect(screen.queryByText('Protégez votre compte')).toBeNull();
    const postponedAt = Number(window.localStorage.getItem('eg-2fa-plus-tard'));
    expect(postponedAt).toBeGreaterThanOrEqual(NOW.getTime());
    expect(postponedAt).toBeLessThan(NOW.getTime() + 60_000);
  });

  it('réapparaît quand le report a plus de trente jours', async () => {
    vi.useFakeTimers({ now: NOW, shouldAdvanceTime: true });
    window.localStorage.setItem('eg-2fa-plus-tard', String(NOW.getTime() - 31 * 86_400_000));
    renderWithTwoFactor(false);
    expect(await screen.findByText('Protégez votre compte')).toBeTruthy();
  });

  it('reste masqué pendant un report récent', async () => {
    vi.useFakeTimers({ now: NOW, shouldAdvanceTime: true });
    window.localStorage.setItem('eg-2fa-plus-tard', String(NOW.getTime() - 29 * 86_400_000));
    renderWithTwoFactor(false);
    expect(await screen.findByRole('heading', { name: 'Contenu' })).toBeTruthy();
    await screen.findByRole('button', { name: 'Notifications, 1 non lues' });
    expect(screen.queryByText('Protégez votre compte')).toBeNull();
  });

  it('ne dit rien quand la double authentification est déjà active', async () => {
    renderWithTwoFactor(true);
    await screen.findByRole('button', { name: 'Notifications, 1 non lues' });
    expect(screen.queryByText('Protégez votre compte')).toBeNull();
  });
});

describe('SpaceShell avec plusieurs agences', () => {
  const PORT = '01934f6e-0000-7000-8000-0000000000a1';
  const HALLES = '01934f6e-0000-7000-8000-0000000000a2';

  afterEach(() => {
    vi.unstubAllGlobals();
    window.history.replaceState(null, '', '/');
  });

  function renderAgencies() {
    vi.stubGlobal('fetch', vi.fn(() => Promise.resolve(new Response(JSON.stringify({
      data: [
        { space: 'organization', label: 'Agence du Port', meta: { organization: PORT, kind: 'agency', role: 'owner' } },
        { space: 'organization', label: 'Agence des Halles', meta: { organization: HALLES, kind: 'agency', role: 'manager' } },
      ],
    }), { status: 200, headers: { 'Content-Type': 'application/json' } }))));
    const onNavigate = vi.fn();
    const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    render(
      <QueryClientProvider client={client}>
        <ShellSourceProvider source={createTestSource()}>
          <OrganizationGate apiUrl="https://api.test" authUrl="https://auth.test" kind="agency">
            <SpaceShell
              spaceLabel="Espace agence"
              logoSrc="/logo.png"
              currentPath="/baux"
              linkComponent={TestLink}
              onNavigate={onNavigate}
              railStorageKey="eg-nav-test"
              navigation={testNavigation}
              bottomItems={testBottomItems}
              accountMenu={{ ...testAccountMenu, switchSpace: { href: 'http://localhost:3040/profils' } }}
              notifications={{ allHref: '/notifications' }}
              searchPages={testPages}
            >
              <h1>Contenu</h1>
            </SpaceShell>
          </OrganizationGate>
        </ShellSourceProvider>
      </QueryClientProvider>,
    );
    return { onNavigate };
  }

  it('liste les agences dans le menu et change sur place, sans passer par la page des profils', async () => {
    const { onNavigate } = renderAgencies();
    await userEvent.click(await screen.findByRole('button', { name: /^Compte, espace de travail/ }));
    await userEvent.click(await screen.findByRole('menuitem', { name: /Changer d'organisation/ }));
    const list = await screen.findByRole('menu', { name: /Changer d'organisation/ });
    expect(within(list).getByRole('menuitemradio', { name: 'Agence du Port' }).getAttribute('aria-checked')).toBe('true');
    expect(within(list).getByRole('menuitemradio', { name: 'Agence des Halles' }).getAttribute('aria-checked')).toBe('false');
    expect(within(list).getByRole('menuitem', { name: 'Autres espaces' }).getAttribute('href')).toBe('http://localhost:3040/profils');

    await userEvent.click(within(list).getByRole('menuitemradio', { name: 'Agence des Halles' }));

    expect(onNavigate).toHaveBeenCalledWith('/');
    await waitFor(() => { expect(window.localStorage.getItem('eg-organisation-agency')).toBe(HALLES); });
  });
});

describe('filterPages', () => {
  it('ignore accents et casse', () => {
    expect(filterPages('ECHEANCE', testPages).map((page) => page.href)).toEqual(['/documents/avis-echeance']);
  });

  it('retourne les premières pages quand la requête est vide', () => {
    expect(filterPages('  ', testPages)).toHaveLength(3);
  });
});
