'use client';

import { Ellipsis } from 'lucide-react';
import { useEffect, useState } from 'react';
import type { ReactNode } from 'react';
import { Alert, BottomNav, SideNav, cx } from '@eguardimmo/ui';
import type { LinkComponent } from '@eguardimmo/ui';
import { resolveNavigation } from '../config/types';
import type {
  AccountMenuConfig,
  AddMenuGroup,
  BottomItem,
  DataSearch,
  HelpMenuItem,
  NavigationSource,
  NotificationsConfig,
  PageResult,
} from '../config/types';
import { useShellChrome } from '../chrome/context';
import type { SearchScope } from '../chrome/context';
import { useShellData } from '../data/queries';
import { useStoredList, useStoredValue } from '../lib/storedValue';
import { CommandPalette } from './CommandPalette';
import { MoreSheet } from './MoreSheet';
import { TopBar } from './TopBar';
import { TwoFactorReminder } from './TwoFactorReminder';
import { TwoFactorRequired } from './TwoFactorRequired';
import { WorkbenchTopBar } from './WorkbenchTopBar';

export interface SpaceShellProps {
  spaceLabel: string;
  logoSrc: string;
  currentPath: string;
  linkComponent: LinkComponent;
  onNavigate: (href: string) => void;
  railStorageKey: string;
  navigation: NavigationSource;
  bottomItems: BottomItem[];
  accountMenu: AccountMenuConfig;
  notifications: NotificationsConfig;
  searchPages: PageResult[];
  addMenu?: AddMenuGroup[];
  helpMenu?: HelpMenuItem[];
  searchPlaceholder?: string;
  searchNote?: string;
  search?: DataSearch;
  subscriptionHref?: string;
  children: ReactNode;
}

const NO_ADD_MENU: AddMenuGroup[] = [];
const NO_HELP_MENU: HelpMenuItem[] = [];
const MAX_PINS = 8;

export function SpaceShell({
  spaceLabel,
  logoSrc,
  currentPath,
  linkComponent: Link,
  onNavigate,
  railStorageKey,
  navigation: navigationSource,
  bottomItems,
  accountMenu,
  notifications,
  searchPages,
  addMenu = NO_ADD_MENU,
  helpMenu = NO_HELP_MENU,
  searchPlaceholder = 'Rechercher une page',
  searchNote = 'La recherche porte sur les pages.',
  search,
  subscriptionHref,
  children,
}: SpaceShellProps) {
  const shell = useShellData();
  const chrome = useShellChrome();
  const [searchScope, setSearchScope] = useState<SearchScope>();
  const [rail, setRail] = useStoredValue(railStorageKey, ['expanded', 'collapsed'] as const, 'expanded');
  const [searchOpen, setSearchOpen] = useState(false);
  const [moreOpen, setMoreOpen] = useState(false);
  const navigation = resolveNavigation(navigationSource, chrome?.counts ? { ...shell.data?.counts, ...chrome.counts } : shell.data?.counts);
  const openSearch = (scope?: SearchScope) => {
    setSearchScope(scope);
    setSearchOpen(true);
  };
  const pinnable = navigation.sections.flatMap((section) => section.entries.flatMap((entry) => (entry.children?.length ? entry.children.map((child) => child.id) : [entry.id])));
  const [pinned, setPinned] = useStoredList(`${railStorageKey}:epingles`, pinnable, MAX_PINS);

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') {
        event.preventDefault();
        setSearchScope(undefined);
        setSearchOpen(true);
      }
    };
    document.addEventListener('keydown', onKeyDown);
    return () => { document.removeEventListener('keydown', onKeyDown); };
  }, []);

  return (
    <div className="flex min-h-dvh flex-col bg-page text-fg">
      <a
        href="#contenu"
        className="sr-only z-50 rounded-md bg-surface px-3 py-2 text-body-strong focus:not-sr-only focus:fixed focus:top-2 focus:left-2"
      >
        Aller au contenu
      </a>
      {chrome ? (
        <WorkbenchTopBar
          chrome={chrome}
          logoSrc={logoSrc}
          shell={shell.data}
          addMenu={addMenu}
          helpMenu={helpMenu}
          accountMenu={accountMenu}
          notifications={notifications}
          onOpenSearch={openSearch}
          onOpenMenu={() => { setMoreOpen(true); }}
          onNavigate={onNavigate}
          Link={Link}
          subscriptionHref={subscriptionHref}
        />
      ) : (
        <TopBar
          spaceLabel={spaceLabel}
          logoSrc={logoSrc}
          shell={shell.data}
          addMenu={addMenu}
          helpMenu={helpMenu}
          accountMenu={accountMenu}
          notifications={notifications}
          collapsed={rail === 'collapsed'}
          onToggleCollapsed={() => { setRail(rail === 'collapsed' ? 'expanded' : 'collapsed'); }}
          onOpenSearch={() => { openSearch(); }}
          onOpenMenu={() => { setMoreOpen(true); }}
          onNavigate={onNavigate}
          Link={Link}
          subscriptionHref={subscriptionHref}
        />
      )}
      <div className="flex min-h-0 flex-1">
        <div className={cx('sticky hidden shrink-0 md:flex', chrome ? 'top-[60px] h-[calc(100dvh-60px)]' : 'top-14 h-[calc(100dvh-56px)]')}>
          <SideNav
            label="Navigation principale"
            sections={navigation.sections}
            footer={navigation.footer}
            currentPath={currentPath}
            collapsed={rail === 'collapsed'}
            linkComponent={Link}
            filterable
            pinned={pinned}
            onPinnedChange={setPinned}
            appearance={chrome ? 'workbench' : 'default'}
            onCollapsedChange={chrome ? (collapsed) => { setRail(collapsed ? 'collapsed' : 'expanded'); } : undefined}
          />
        </div>
        <main
          id="contenu"
          tabIndex={-1}
          className={cx(
            'flex min-w-0 flex-1 flex-col px-4 pt-4 pb-32 outline-none md:pb-24',
            chrome ? 'gap-3.5 [--shell-top:3.75rem] [--table-sticky-top:3.75rem] md:px-7' : 'gap-3 [--table-sticky-top:3.5rem] md:px-6',
          )}
        >
          {shell.twoFactorRequired ? (
            <TwoFactorRequired />
          ) : (
            <>
              {shell.isError ? (
                <Alert tone="danger" title="Le compte n’a pas pu être chargé">
                  Les compteurs et notifications sont indisponibles. Rechargez la page.
                </Alert>
              ) : null}
              <TwoFactorReminder />
              {children}
            </>
          )}
        </main>
      </div>
      <BottomNav
        label="Navigation principale, mobile"
        currentPath={currentPath}
        linkComponent={Link}
        className="sticky bottom-0 z-30 md:hidden"
        items={[
          ...bottomItems,
          { id: 'plus', label: 'Plus', icon: Ellipsis, onSelect: () => { setMoreOpen(true); }, expanded: moreOpen },
        ]}
      />
      <CommandPalette
        pages={searchPages}
        placeholder={searchPlaceholder}
        note={searchNote}
        open={searchOpen}
        onOpenChange={setSearchOpen}
        onNavigate={onNavigate}
        search={search}
        scope={searchScope}
      />
      <MoreSheet
        open={moreOpen}
        onOpenChange={setMoreOpen}
        navigation={navigation}
        excluded={bottomItems.map((item) => item.id)}
        Link={Link}
      />
    </div>
  );
}
