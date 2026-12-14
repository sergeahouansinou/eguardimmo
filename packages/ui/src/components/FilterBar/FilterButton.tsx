'use client';

import { ChevronDown } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import type { ReactNode } from 'react';
import { cx } from '../../lib/cx';
import { focusRing } from '../../lib/focus';
import { Button } from '../Button/Button';
import { Icon } from '../Icon/Icon';
import { Popover, PopoverClose, PopoverContent, PopoverTrigger } from '../Popover/Popover';

export interface FilterButtonProps {
  label: string;
  icon?: LucideIcon;
  value?: string | undefined;
  count?: number | undefined;
  onClear?: () => void;
  children: ReactNode;
}

export function FilterButton({ label, icon, value, count, onClear, children }: FilterButtonProps) {
  const active = Boolean(value) || (count ?? 0) > 0;
  const name = [label, value, count ? `${String(count)} actifs` : null].filter(Boolean).join(', ');
  return (
    <Popover>
      <PopoverTrigger
        aria-label={name}
        className={cx(
          'inline-flex h-10 shrink-0 items-center gap-1.5 rounded-md border pr-2.5 pl-3 text-body font-medium whitespace-nowrap',
          active ? 'border-action bg-action-subtle text-action-on-subtle' : 'border-line bg-surface text-fg-muted hover:bg-muted',
          focusRing,
        )}
      >
        {icon ? <Icon icon={icon} className={active ? undefined : 'text-fg-subtle'} /> : null}
        <span className={cx(icon && 'hidden sm:inline')}>{label}</span>
        {value ? <span className="max-w-40 truncate font-semibold">{value}</span> : null}
        {count ? (
          <span className="inline-flex h-[18px] min-w-[18px] items-center justify-center rounded-full bg-action px-1 text-[11px] font-semibold text-on-action tabular-nums">{count}</span>
        ) : null}
        <Icon icon={ChevronDown} className={active ? undefined : 'text-fg-subtle'} />
      </PopoverTrigger>
      <PopoverContent aria-label={label} align="start" className="max-h-[var(--radix-popover-content-available-height)] w-80">
        <p className="border-b border-line px-4 py-3 text-body-strong font-semibold text-fg">{label}</p>
        <div className="flex min-h-0 flex-col gap-4 overflow-y-auto px-4 py-3">{children}</div>
        <div className="flex items-center justify-between gap-2 border-t border-line bg-page px-4 py-3">
          {onClear ? (
            <Button variant="ghost" size="sm" disabled={!active} onClick={onClear}>
              Effacer
            </Button>
          ) : <span />}
          <PopoverClose asChild>
            <Button size="sm">Fermer</Button>
          </PopoverClose>
        </div>
      </PopoverContent>
    </Popover>
  );
}
