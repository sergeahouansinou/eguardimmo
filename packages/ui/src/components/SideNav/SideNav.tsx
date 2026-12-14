'use client';

import { PanelLeftClose, PanelLeftOpen } from 'lucide-react';
import { useState } from 'react';
import { cx } from '../../lib/cx';
import { Icon } from '../Icon/Icon';
import { IconButton } from '../IconButton/IconButton';
import { Tooltip } from '../Tooltip/Tooltip';
import { Anchor } from './Anchor';
import { NavFilter, NavResults } from './NavFilter';
import { indexLinks, matchLinks, pinnedEntries } from './navIndex';
import { ExpandedEntry, NavGroup } from './NavGroup';
import type { PinControl } from './PinToggle';
import { RailEntry } from './RailEntry';
import { navFocus } from './styles';
import type { LinkComponent, NavEntry, NavSection } from './types';

export interface SideNavProps {
  label: string;
  sections: NavSection[];
  footer?: NavEntry[];
  currentPath: string;
  collapsed?: boolean;
  linkComponent?: LinkComponent;
  className?: string;
  filterable?: boolean;
  pinned?: readonly string[];
  onPinnedChange?: (ids: string[]) => void;
  appearance?: 'default' | 'workbench';
  onCollapsedChange?: (collapsed: boolean) => void;
}

const NO_PINS: readonly string[] = [];

export function SideNav({
  label,
  sections,
  footer = [],
  currentPath,
  collapsed = false,
  linkComponent: Link = Anchor,
  className,
  filterable = false,
  pinned = NO_PINS,
  onPinnedChange,
  appearance = 'default',
  onCollapsedChange,
}: SideNavProps) {
  const compact = appearance === 'workbench';
  const [query, setQuery] = useState('');
  const index = indexLinks(sections, footer);
  const pinnedList = pinnedEntries(index, pinned);
  const pins: PinControl | null = onPinnedChange
    ? {
        isPinned: (id) => pinned.includes(id),
        toggle: (id) => { onPinnedChange(pinned.includes(id) ? pinned.filter((candidate) => candidate !== id) : [...pinned, id]); },
      }
    : null;
  const pinnedSection: NavSection[] = pinnedList.length > 0 ? [{ id: 'epingles', label: 'Épinglés', entries: pinnedList }] : [];

  if (collapsed) {
    return (
      <nav
        aria-label={label}
        className={cx('flex w-[72px] shrink-0 flex-col items-center gap-0.5 overflow-y-auto bg-nav py-3', className)}
      >
        {[...sections.filter((section) => section.headless), ...pinnedSection, ...sections.filter((section) => !section.headless)].map((section, position) => (
          <ul key={section.id} aria-label={section.label} className="flex w-full flex-col items-center gap-0.5">
            {position > 0 ? <li aria-hidden="true" className="my-2 h-px w-8 bg-nav-fg/15" /> : null}
            {section.entries.map((entry) => (
              <li key={entry.id}>
                <RailEntry entry={entry} currentPath={currentPath} Link={Link} />
              </li>
            ))}
          </ul>
        ))}
        {footer.length > 0 ? (
          <ul className="mt-auto flex w-full flex-col items-center gap-0.5 border-t border-nav-fg/15 pt-2">
            {footer.map((entry) => (
              <li key={entry.id}>
                <RailEntry entry={entry} currentPath={currentPath} Link={Link} />
              </li>
            ))}
          </ul>
        ) : null}
        {onCollapsedChange ? (
          <Tooltip content="Déplier le menu" side="right">
            <IconButton variant="nav" size="lg" icon={PanelLeftOpen} label="Déplier le menu" className={cx('shrink-0', footer.length === 0 && 'mt-auto')} onClick={() => { onCollapsedChange(false); }} />
          </Tooltip>
        ) : null}
      </nav>
    );
  }

  return (
    <nav
      aria-label={label}
      className={cx(
        'flex shrink-0 flex-col overflow-y-auto bg-nav py-3 text-nav-fg',
        compact ? 'w-64 gap-2.5 px-2.5' : 'w-[232px] gap-3.5 px-2',
        className,
      )}
    >
      {filterable ? <NavFilter query={query} onQueryChange={setQuery} /> : null}
      {query.trim() !== '' ? (
        <NavResults results={matchLinks(index, query)} currentPath={currentPath} Link={Link} onPick={() => { setQuery(''); }} />
      ) : (
        <>
          {sections.filter((section) => section.headless).map((section) => (
            <NavGroup key={section.id} section={section} currentPath={currentPath} Link={Link} pins={pins} />
          ))}
          {pinnedSection.map((section) => (
            <NavGroup key={section.id} section={section} currentPath={currentPath} Link={Link} pins={pins} pinnedGroup compact={compact} />
          ))}
          {sections.filter((section) => !section.headless).map((section) => (
            <NavGroup key={section.id} section={section} currentPath={currentPath} Link={Link} pins={pins} compact={compact} />
          ))}
        </>
      )}
      {footer.length > 0 || onCollapsedChange ? (
        <div className={cx('mt-auto flex flex-col gap-px', compact && 'border-t border-nav-fg/15 pt-2')}>
          {footer.length > 0 ? (
            <ul className="flex flex-col gap-0.5">
              {footer.map((entry) => (
                <li key={entry.id}>
                  <ExpandedEntry entry={entry} currentPath={currentPath} Link={Link} />
                </li>
              ))}
            </ul>
          ) : null}
          {onCollapsedChange ? (
            <button
              type="button"
              onClick={() => { onCollapsedChange(true); }}
              className={cx('flex h-8 shrink-0 items-center gap-2.5 rounded-md px-2.5 text-left text-[13px] leading-5 font-medium text-nav-muted hover:bg-nav-fg/10 hover:text-nav-fg', navFocus)}
            >
              <Icon icon={PanelLeftClose} className="size-[18px]" />
              Réduire le menu
            </button>
          ) : null}
        </div>
      ) : null}
    </nav>
  );
}
