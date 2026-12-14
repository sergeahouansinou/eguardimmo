import { ArrowRight } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import type { ComponentProps, ReactNode } from 'react';
import { cx } from '../../lib/cx';
import { focusRing } from '../../lib/focus';
import { Icon } from '../Icon/Icon';

export function KpiGrid({ className, ...props }: ComponentProps<'div'>) {
  return <div {...props} className={cx('grid grid-cols-[repeat(auto-fit,minmax(min(100%,12rem),1fr))] gap-2.5', className)} />;
}

export interface KpiCardProps {
  label: string;
  value: ReactNode;
  detail?: ReactNode;
  icon?: LucideIcon;
  tone?: 'default' | 'danger';
  action?: string;
  selected?: boolean;
  onSelect?: () => void;
}

export function KpiCard({ label, value, detail, icon, tone = 'default', action, selected, onSelect }: KpiCardProps) {
  const body = (
    <>
      <span className="flex min-w-0 flex-wrap items-center justify-between gap-x-2">
        <span className="flex min-w-0 items-center gap-1.5 text-caption leading-[18px] text-fg-subtle">
          {icon ? <Icon icon={icon} size={14} className="shrink-0" /> : null}
          <span className="truncate">{label}</span>
        </span>
        {onSelect && action ? (
          <span className="inline-flex shrink-0 items-center gap-1 text-caption font-semibold text-action-on-subtle">
            {action}
            <Icon icon={ArrowRight} size={14} />
          </span>
        ) : null}
      </span>
      <span className="flex min-w-0 items-baseline gap-2">
        <span className={cx('shrink-0 text-[17px] leading-6 font-semibold whitespace-nowrap tabular-nums', tone === 'danger' ? 'text-fg-danger' : 'text-fg')}>
          {value}
        </span>
        {detail ? <span className="min-w-0 truncate text-caption font-normal text-fg-subtle">{detail}</span> : null}
      </span>
    </>
  );
  const classes = cx(
    'flex min-w-0 flex-col rounded-[10px] border bg-surface px-3 py-2 text-left',
    selected === true ? 'border-action bg-action-subtle/50 ring-1 ring-action ring-inset' : 'border-line',
  );
  if (!onSelect) {
    return (
      <section aria-label={label} className={classes}>
        {body}
      </section>
    );
  }
  return (
    <button type="button" onClick={onSelect} aria-pressed={selected} className={cx(classes, 'hover:border-line-control', focusRing)}>
      {body}
    </button>
  );
}
