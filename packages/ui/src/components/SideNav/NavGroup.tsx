import { ChevronDown, ChevronRight } from 'lucide-react';
import { useState } from 'react';
import { cx } from '../../lib/cx';
import { Icon } from '../Icon/Icon';
import { PinToggle } from './PinToggle';
import type { PinControl } from './PinToggle';
import { activeBar, itemBase, navFocus } from './styles';
import { activeChildHref, isEntryActive } from './types';
import type { LinkComponent, NavEntry, NavSection } from './types';

interface EntryProps {
  entry: NavEntry;
  currentPath: string;
  Link: LinkComponent;
  pins?: PinControl | null;
  pinnedGroup?: boolean;
}

export interface NavGroupProps {
  section: NavSection;
  currentPath: string;
  Link: LinkComponent;
  pins?: PinControl | null;
  pinnedGroup?: boolean;
  compact?: boolean;
}

export function NavGroup({ section, currentPath, Link, pins = null, pinnedGroup = false, compact = false }: NavGroupProps) {
  const [choice, setChoice] = useState<boolean | null>(null);
  const open = choice ?? (!compact || pinnedGroup || section.entries.some((entry) => isEntryActive(entry, currentPath)));
  const alerts = compact ? alertTotal(section) : 0;
  const listId = `nav-${section.id}`;
  if (section.headless) {
    return (
      <ul aria-label={section.label} className="flex flex-col gap-0.5">
        {section.entries.map((entry) => (
          <li key={entry.id}>
            <ExpandedEntry entry={entry} currentPath={currentPath} Link={Link} pins={pins} />
          </li>
        ))}
      </ul>
    );
  }
  return (
    <div className="flex flex-col gap-0.5">
      <button
        type="button"
        aria-expanded={open}
        aria-controls={listId}
        onClick={() => { setChoice(!open); }}
        className={cx(
          'flex min-h-6 w-full items-center justify-between pt-0.5 pr-2 pb-1 pl-2.5 text-left text-[11px] leading-4 font-semibold tracking-[0.06em] text-nav-muted uppercase',
          navFocus,
        )}
      >
        <span className="min-w-0 truncate">{section.label}</span>
        <span className="flex shrink-0 items-center gap-1.5">
          {open ? null : (
            <span className={cx('font-medium tracking-normal normal-case', alerts > 0 && 'font-semibold text-nav-alert')}>
              {compact ? compactSummary(section, alerts) : groupSummary(section)}
            </span>
          )}
          <Icon icon={open ? ChevronDown : ChevronRight} size={14} />
        </span>
      </button>
      {open ? (
        <ul id={listId} className="flex flex-col gap-0.5">
          {section.entries.map((entry) => (
            <li key={entry.id}>
              <ExpandedEntry entry={entry} currentPath={currentPath} Link={Link} pins={section.pinnable === false ? null : pins} pinnedGroup={pinnedGroup} />
            </li>
          ))}
        </ul>
      ) : null}
    </div>
  );
}

function groupSummary(section: NavSection): string {
  const pending = section.entries.reduce((sum, entry) => sum + (entry.count ?? 0), 0);
  if (pending > 0) return `${String(pending)} à traiter`;
  const items = section.entries.length;
  return items > 1 ? `${String(items)} menus` : '1 menu';
}

function alertTotal(section: NavSection): number {
  return section.entries
    .flatMap((entry) => [entry, ...(entry.children ?? [])])
    .reduce((sum, link) => sum + (link.countTone === 'alert' ? (link.count ?? 0) : 0), 0);
}

function compactSummary(section: NavSection, alerts: number): string {
  return alerts > 0 ? `${String(alerts)} à traiter` : String(section.entries.length);
}

function CountPill({ value, alert = false }: { value: number; alert?: boolean }) {
  return (
    <span
      className={cx(
        'h-[18px] min-w-5 rounded-full px-1.5 text-center text-caption leading-[18px] font-semibold',
        alert ? 'bg-danger-solid text-on-action' : 'bg-accent text-on-accent',
      )}
    >
      {value}
    </span>
  );
}

export function ExpandedEntry({ entry, currentPath, Link, pins = null, pinnedGroup = false }: EntryProps) {
  const active = isEntryActive(entry, currentPath);
  const [open, setOpen] = useState(active);
  const children = entry.children ?? [];
  const activeChild = activeChildHref(children, currentPath);

  if (children.length === 0) {
    return (
      <div className="group/item relative">
        <Link
          href={entry.href}
          aria-current={active ? 'page' : undefined}
          className={cx(
            itemBase,
            pinnedGroup && 'pr-9',
            active ? cx('bg-nav-active-bg text-nav-active', activeBar) : 'text-nav-fg hover:bg-nav-fg/10',
          )}
        >
          <Icon icon={entry.icon} className={cx('size-[18px]', active ? 'text-nav-active' : 'text-nav-muted')} />
          <span className="min-w-0 flex-1 truncate">{entry.label}</span>
          {entry.count ? (
            <span className={cx(pins && 'group-hover/item:invisible group-focus-within/item:invisible')}>
              <CountPill value={entry.count} alert={entry.countTone === 'alert'} />
            </span>
          ) : null}
        </Link>
        {pins ? <PinToggle id={entry.id} label={entry.label} pins={pins} always={pinnedGroup} /> : null}
      </div>
    );
  }

  const subId = `nav-sub-${entry.id}`;
  return (
    <>
      <button
        type="button"
        aria-expanded={open}
        aria-controls={subId}
        onClick={() => { setOpen((value) => !value); }}
        className={cx(itemBase, active ? 'font-semibold text-nav-fg' : 'text-nav-fg hover:bg-nav-fg/10')}
      >
        <Icon icon={entry.icon} className={cx('size-[18px]', active ? 'text-nav-active' : 'text-nav-muted')} />
        <span className="min-w-0 flex-1 truncate text-left">{entry.label}</span>
        {entry.count ? <CountPill value={entry.count} alert={entry.countTone === 'alert'} /> : null}
        <Icon icon={open ? ChevronDown : ChevronRight} size={14} className="text-nav-muted" />
      </button>
      {open ? (
        <ul id={subId} className="mt-0.5 mb-1.5 ml-[18px] flex flex-col gap-px border-l border-nav-fg/15 pl-2.5">
          {children.map((child) => {
            const childActive = child.href === activeChild;
            return (
              <li key={child.id} className="group/item relative">
                <Link
                  href={child.href}
                  aria-current={childActive ? 'page' : undefined}
                  className={cx(
                    'relative flex h-[30px] items-center rounded-sm px-2 text-[13px] leading-5 font-medium whitespace-nowrap',
                    navFocus,
                    childActive
                      ? "bg-nav-active-bg text-nav-active before:absolute before:top-[7px] before:bottom-[7px] before:-left-[11px] before:w-0.5 before:rounded-xs before:bg-nav-active before:content-['']"
                      : 'text-nav-fg/80 hover:bg-nav-fg/10',
                  )}
                >
                  {child.label}
                  {child.count ? <span className="ml-auto pl-2"><CountPill value={child.count} alert={child.countTone === 'alert'} /></span> : null}
                </Link>
                {pins ? <PinToggle id={child.id} label={child.label} pins={pins} /> : null}
              </li>
            );
          })}
        </ul>
      ) : null}
    </>
  );
}
