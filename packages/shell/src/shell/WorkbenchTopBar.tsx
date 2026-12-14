'use client';

import { ChevronDown, CircleQuestionMark, Menu as MenuIcon, Plus, Search } from 'lucide-react';
import { Button, Icon, IconButton, Kbd, Menu, MenuContent, MenuItem, MenuTrigger, Tooltip } from '@eguardimmo/ui';
import type { ShellChrome, SearchScope } from '../chrome/context';
import { ApiNotificationsPanel } from '../notifications/api/ApiNotificationsPanel';
import { useNotificationsApi } from '../notifications/api/context';
import { AccountMenu } from './AccountMenu';
import { NotificationsPanel } from './NotificationsPanel';
import { PlanBadge } from './PlanBadge';
import type { TopBarProps } from './TopBar';
import { AddMenu, HelpMenu } from './TopBarMenus';

export type WorkbenchTopBarProps = Omit<TopBarProps, 'collapsed' | 'onToggleCollapsed' | 'spaceLabel' | 'onOpenSearch'> & {
  chrome: ShellChrome;
  onOpenSearch: (scope?: SearchScope) => void;
};

export function WorkbenchTopBar({
  chrome,
  logoSrc,
  shell,
  addMenu,
  helpMenu,
  accountMenu,
  notifications,
  onOpenSearch,
  onOpenMenu,
  onNavigate,
  Link,
  subscriptionHref,
}: WorkbenchTopBarProps) {
  const notificationsApi = useNotificationsApi();
  const scopes = chrome.searchScopes ?? [];
  return (
    <header className="sticky top-0 z-40 flex h-[60px] shrink-0 items-center gap-1 border-b border-line bg-surface px-2 md:gap-3 md:pr-4 md:pl-3">
      <span className="contents md:hidden">
        <Tooltip content="Ouvrir le menu" side="bottom">
          <IconButton label="Ouvrir le menu" icon={MenuIcon} size="md" onClick={onOpenMenu} />
        </Tooltip>
      </span>
      <div className="flex shrink-0 items-center gap-2 lg:w-52">
        <Link
          href="/"
          aria-label={`${chrome.brand}, accueil`}
          className="flex shrink-0 items-center gap-2 rounded-sm focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus"
        >
          <img src={logoSrc} alt="" width={24} height={24} className="block size-6 rounded-full" />
          <b aria-hidden="true" className="hidden text-[15px] leading-5 font-bold tracking-[-0.01em] text-fg lg:inline">{chrome.brand}</b>
        </Link>
        <span className="hidden h-7 items-center rounded-sm bg-action-subtle px-2 text-[13px] leading-5 font-semibold whitespace-nowrap text-action-on-subtle min-[360px]:inline-flex">
          {chrome.spaceTag}
        </span>
      </div>
      <div className="hidden h-10 max-w-[640px] min-w-0 flex-1 items-center gap-2 rounded-md border border-line-control bg-surface pr-1.5 pl-3 focus-within:border-action hover:border-line-strong md:flex">
        <button
          type="button"
          onClick={() => { onOpenSearch(); }}
          aria-keyshortcuts="Meta+K Control+K"
          aria-label="Rechercher"
          className="flex h-full min-w-0 flex-1 items-center gap-2 text-left text-body text-fg-subtle focus-visible:outline-2 focus-visible:outline-focus"
        >
          <Icon icon={Search} size={20} className="shrink-0 text-fg-muted" />
          <span className="min-w-0 truncate">{chrome.searchPrompt}</span>
        </button>
        {scopes.length > 0 ? (
          <span className="hidden lg:contents">
            <Menu>
              <MenuTrigger
                aria-label="Choisir où chercher"
                className="inline-flex h-7 shrink-0 items-center gap-1 rounded-sm bg-action-subtle px-2 text-caption font-semibold text-action-on-subtle focus-visible:outline-2 focus-visible:outline-focus"
              >
                Partout
                <Icon icon={ChevronDown} size={14} />
              </MenuTrigger>
              <MenuContent>
                <MenuItem onSelect={() => { onOpenSearch(); }}>Partout</MenuItem>
                {scopes.map((scope) => (
                  <MenuItem key={scope.id} onSelect={() => { onOpenSearch(scope); }}>
                    {scope.label}
                  </MenuItem>
                ))}
              </MenuContent>
            </Menu>
          </span>
        ) : null}
        <Kbd aria-hidden="true">⌘K</Kbd>
      </div>
      <div className="ml-auto flex shrink-0 items-center gap-1 md:gap-2">
        <span className="contents md:hidden">
          <Tooltip content="Rechercher" side="bottom">
            <IconButton label="Rechercher" icon={Search} size="md" onClick={() => { onOpenSearch(); }} />
          </Tooltip>
        </span>
        {addMenu.length > 0 ? (
          <AddMenu groups={addMenu} onNavigate={onNavigate}>
            <Button aria-label={chrome.createLabel} className="h-9! rounded-md! px-2.5! md:h-10! md:pr-3!">
              <Icon icon={Plus} />
              <span className="hidden md:inline">{chrome.createLabel}</span>
              <Icon icon={ChevronDown} size={14} className="hidden md:block" />
            </Button>
          </AddMenu>
        ) : null}
        {helpMenu.length > 0 ? (
          <Tooltip content="Aide" side="bottom">
            <span className="hidden md:inline-flex">
              <HelpMenu items={helpMenu} onNavigate={onNavigate}>
                <IconButton label="Aide" icon={CircleQuestionMark} size="md" />
              </HelpMenu>
            </span>
          </Tooltip>
        ) : null}
        {shell ? (
          <>
            {notificationsApi ? (
              <ApiNotificationsPanel api={notificationsApi} config={notifications} Link={Link} onNavigate={onNavigate} large />
            ) : (
              <NotificationsPanel notifications={shell.notifications} config={notifications} Link={Link} onNavigate={onNavigate} large />
            )}
            {shell.workspace.subscription && subscriptionHref ? (
              <>
                <span aria-hidden="true" className="hidden h-7 w-px bg-line md:block" />
                <span className="hidden md:contents">
                  <PlanBadge subscription={shell.workspace.subscription} href={subscriptionHref} Link={Link} appearance="workbench" />
                </span>
              </>
            ) : null}
            <AccountMenu shell={shell} config={accountMenu} onNavigate={onNavigate} trigger="workbench" />
          </>
        ) : (
          <span aria-hidden="true" className="h-9 w-16 animate-pulse rounded-md bg-muted md:h-11 md:w-[220px]" />
        )}
      </div>
    </header>
  );
}
