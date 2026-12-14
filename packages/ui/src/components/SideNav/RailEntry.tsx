import { cx } from '../../lib/cx';
import { Icon } from '../Icon/Icon';
import { Popover, PopoverContent, PopoverTrigger } from '../Popover/Popover';
import { Tooltip } from '../Tooltip/Tooltip';
import { navFocus } from './styles';
import { activeChildHref, isEntryActive } from './types';
import type { LinkComponent, NavEntry } from './types';

const railItem = cx('relative flex size-11 items-center justify-center rounded-[10px]', navFocus);

function RailBadge({ value, alert = false }: { value: number; alert?: boolean }) {
  return (
    <span
      className={cx(
        'absolute top-1 right-0.5 box-content h-4 min-w-4 translate-x-1/4 -translate-y-1/4 rounded-full border-2 border-nav px-1 text-center text-[10px] leading-3 font-bold',
        alert ? 'bg-danger-solid text-on-action' : 'bg-accent text-on-accent',
      )}
    >
      {value}
    </span>
  );
}

export function RailEntry({ entry, currentPath, Link }: { entry: NavEntry; currentPath: string; Link: LinkComponent }) {
  const active = isEntryActive(entry, currentPath);
  const tone = active
    ? "bg-nav-active-bg text-nav-active before:absolute before:top-3 before:bottom-3 before:-left-3.5 before:w-[3px] before:rounded-r-[3px] before:bg-nav-active before:content-['']"
    : 'text-nav-muted hover:bg-nav-fg/10 hover:text-nav-fg';
  const children = entry.children ?? [];
  const activeChild = activeChildHref(children, currentPath);

  if (children.length === 0) {
    return (
      <Tooltip content={entry.label} side="right">
        <Link href={entry.href} aria-label={entry.label} aria-current={active ? 'page' : undefined} className={cx(railItem, tone)}>
          <Icon icon={entry.icon} size={20} />
          {entry.count ? <RailBadge value={entry.count} alert={entry.countTone === 'alert'} /> : null}
        </Link>
      </Tooltip>
    );
  }

  return (
    <Popover>
      <PopoverTrigger aria-label={entry.label} className={cx(railItem, tone)}>
        <Icon icon={entry.icon} size={20} />
        {entry.count ? <RailBadge value={entry.count} alert={entry.countTone === 'alert'} /> : null}
        <span aria-hidden="true" className="absolute right-[5px] bottom-[5px] size-0 border-4 border-transparent border-r-current border-b-current opacity-55" />
      </PopoverTrigger>
      <PopoverContent
        aria-label={entry.label}
        side="right"
        align="start"
        className="w-[168px] gap-px border-nav-fg/15 bg-nav p-1.5"
      >
        <span className="px-2 pt-1 pb-1.5 text-[11px] leading-4 font-semibold tracking-[0.06em] text-nav-muted uppercase">
          {entry.label}
        </span>
        {children.map((child) => {
          const childActive = child.href === activeChild;
          return (
            <Link
              key={child.id}
              href={child.href}
              aria-current={childActive ? 'page' : undefined}
              className={cx(
                'flex h-[30px] items-center rounded-sm px-2 text-[13px] leading-5 font-medium whitespace-nowrap',
                navFocus,
                childActive ? 'bg-nav-active-bg text-nav-active' : 'text-nav-fg hover:bg-nav-fg/10',
              )}
            >
              {child.label}
            </Link>
          );
        })}
      </PopoverContent>
    </Popover>
  );
}
