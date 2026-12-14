'use client';

import { Fragment } from 'react';
import type { ReactNode } from 'react';
import { Kbd, Menu, MenuContent, MenuItem, MenuLabel, MenuSeparator, MenuTrigger } from '@eguardimmo/ui';
import type { AddMenuGroup, HelpMenuItem } from '../config/types';

export function AddMenu({ groups, onNavigate, children }: { groups: AddMenuGroup[]; onNavigate: (href: string) => void; children: ReactNode }) {
  return (
    <Menu>
      <MenuTrigger asChild>{children}</MenuTrigger>
      <MenuContent>
        {groups.map((group, index) => (
          <Fragment key={group.label}>
            {index > 0 ? <MenuSeparator /> : null}
            <MenuLabel>{group.label}</MenuLabel>
            {group.items.map((item) => (
              <MenuItem key={item.id} onSelect={() => { onNavigate(item.href); }}>
                {item.label}
              </MenuItem>
            ))}
          </Fragment>
        ))}
      </MenuContent>
    </Menu>
  );
}

export function HelpMenu({ items, onNavigate, children }: { items: HelpMenuItem[]; onNavigate: (href: string) => void; children: ReactNode }) {
  return (
    <Menu>
      <MenuTrigger asChild>{children}</MenuTrigger>
      <MenuContent>
        <MenuLabel>Aide</MenuLabel>
        {items.map((item) => (
          <Fragment key={item.id}>
            {item.separatorBefore ? <MenuSeparator /> : null}
            <MenuItem meta={item.shortcut ? <Kbd>{item.shortcut}</Kbd> : undefined} onSelect={() => { onNavigate(item.href); }}>
              {item.label}
            </MenuItem>
          </Fragment>
        ))}
      </MenuContent>
    </Menu>
  );
}
