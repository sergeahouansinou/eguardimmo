'use client';

import { BuildingComplex, ChevronDown, ChevronsUpDown, LogOut, SunMoon } from 'lucide-react';
import {
  Avatar,
  Badge,
  Icon,
  Menu,
  MenuContent,
  MenuItem,
  MenuLabel,
  MenuRadioGroup,
  MenuRadioItem,
  MenuSegmented,
  MenuSeparator,
  MenuSub,
  MenuSubContent,
  MenuSubTrigger,
  MenuTrigger,
} from '@eguardimmo/ui';
import { Fragment } from 'react';
import type { AccountMenuConfig, AccountMenuItem } from '../config/types';
import type { ShellData } from '../data/schemas';
import { isExternalHref } from '../lib/spaceUrls';
import { useOrganizationSwitcher } from '../session/OrganizationGate';
import { THEMES, useTheme } from '../lib/theme';
import type { ThemeChoice } from '../lib/theme';

const themeOptions: { value: ThemeChoice; label: string }[] = [
  { value: 'light', label: 'Clair' },
  { value: 'dark', label: 'Sombre' },
  { value: 'auto', label: 'Auto' },
];

export interface AccountMenuProps {
  shell: ShellData;
  config: AccountMenuConfig;
  onNavigate: (href: string) => void;
  trigger?: 'default' | 'workbench';
}

function workspaceInitials(name: string): string {
  return name.split(/\s+/).slice(0, 2).map((word) => Array.from(word)[0] ?? '').join('').toUpperCase();
}

export function AccountMenu({ shell, config, onNavigate, trigger = 'default' }: AccountMenuProps) {
  const [theme, setTheme] = useTheme();
  const switcher = useOrganizationSwitcher();
  const { user, workspace } = shell;
  const workspaceLabel = (
    <span className="flex flex-col">
      <b className="truncate text-[13px] leading-4 font-medium">{workspace.name}</b>
      {workspace.ownerName ? (
        <span className="truncate text-[11px] leading-[14px] text-fg-subtle">Espace de {workspace.ownerName}</span>
      ) : null}
    </span>
  );
  const go = (href: string) => () => { onNavigate(href); };
  const target = (href: string) => (isExternalHref(href) ? { href } : { onSelect: go(href) });
  const renderItem = (item: AccountMenuItem) => (
    <MenuItem key={item.id} icon={item.icon} meta={item.meta?.(shell)} {...target(item.href)}>
      {item.label}
    </MenuItem>
  );

  return (
    <Menu>
      {trigger === 'workbench' ? (
        <MenuTrigger
          aria-label={`Compte, espace de travail ${workspace.name}`}
          className="inline-flex h-10 shrink-0 items-center gap-2 rounded-md border border-line bg-surface px-1 text-left hover:bg-muted focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus data-[state=open]:border-action md:h-11 md:pr-2"
        >
          <span aria-hidden="true" className="hidden size-8 shrink-0 items-center justify-center rounded-md bg-nav text-caption font-bold text-nav-active md:inline-flex">
            {workspaceInitials(workspace.name)}
          </span>
          <span className="hidden max-w-[190px] min-w-0 flex-col lg:flex">
            <b className="truncate text-[13px] leading-4 font-semibold text-fg">{workspace.name}</b>
            <span className="truncate text-caption text-fg-subtle">{`${user.fullName} · ${config.roleLabels?.[workspace.role] ?? workspace.role}`}</span>
          </span>
          <span aria-hidden="true" className="inline-flex size-7 shrink-0 items-center justify-center rounded-full bg-accent text-[11px] leading-3 font-semibold text-on-accent">
            {user.initials}
          </span>
          <Icon icon={ChevronsUpDown} size={14} className="hidden text-fg-subtle md:block" />
        </MenuTrigger>
      ) : (
        <MenuTrigger
          aria-label={`Compte, espace de travail ${workspace.name}`}
          className="inline-flex h-8 items-center gap-1.5 rounded-md border border-line bg-surface pr-2 pl-1 text-body-strong text-fg-muted hover:bg-muted focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus data-[state=open]:border-action"
        >
          <Avatar initials={user.initials} />
          <span className="hidden max-w-[180px] truncate md:inline">{workspace.name}</span>
          <Icon icon={ChevronDown} size={14} className="hidden text-fg-subtle md:block" />
        </MenuTrigger>
      )}
      <MenuContent width="md" className="rounded-lg" aria-label="Menu du compte" aria-labelledby={undefined}>
        <div className="flex items-center gap-2.5 p-2">
          <Avatar initials={user.initials} size="lg" />
          <div className="flex min-w-0 flex-1 flex-col">
            <b className="truncate text-body font-semibold text-fg">{user.fullName}</b>
            <span className="truncate text-caption font-normal text-fg-subtle">{user.email}</span>
          </div>
          <Badge tone="info">{config.roleLabels?.[workspace.role] ?? workspace.role}</Badge>
        </div>
        {switcher && switcher.organizations.length > 1 ? (
          <MenuSub>
            <MenuSubTrigger
              icon={BuildingComplex}
              aria-label={`Changer d'organisation, ${workspace.name} ouverte`}
              className="mx-1 mb-1 h-10 w-auto border border-line bg-page"
            >
              {workspaceLabel}
            </MenuSubTrigger>
            <MenuSubContent width="md">
              <MenuRadioGroup
                value={switcher.current}
                onValueChange={(organization) => {
                  if (organization === switcher.current) return;
                  switcher.switchTo(organization);
                  onNavigate('/');
                }}
              >
                {switcher.organizations.map((organization) => (
                  <MenuRadioItem key={organization.organization} value={organization.organization}>
                    {organization.name}
                  </MenuRadioItem>
                ))}
              </MenuRadioGroup>
              {config.switchSpace ? (
                <>
                  <MenuSeparator />
                  <MenuItem {...target(config.switchSpace.href)}>Autres espaces</MenuItem>
                </>
              ) : null}
            </MenuSubContent>
          </MenuSub>
        ) : config.switchSpace ? (
          <MenuItem
            icon={BuildingComplex}
            meta={<Icon icon={ChevronsUpDown} size={16} />}
            {...target(config.switchSpace.href)}
            aria-label="Changer d'espace"
            className="mx-1 mb-1 h-10 w-auto border border-line bg-page"
          >
            {workspaceLabel}
          </MenuItem>
        ) : null}
        {config.groups.map((group) => (
          <Fragment key={group.id}>
            <MenuSeparator />
            <MenuLabel>{group.label}</MenuLabel>
            {group.items.map(renderItem)}
          </Fragment>
        ))}
        <MenuSeparator />
        <MenuSegmented
          label="Apparence"
          icon={SunMoon}
          value={theme}
          options={themeOptions}
          onValueChange={(value) => {
            const next = THEMES.find((candidate) => candidate === value);
            if (next) setTheme(next);
          }}
        />
        {config.footerItems?.map(renderItem)}
        <MenuSeparator />
        <MenuItem icon={LogOut} tone="danger" {...target(config.signOut.href)}>Se déconnecter</MenuItem>
      </MenuContent>
    </Menu>
  );
}
