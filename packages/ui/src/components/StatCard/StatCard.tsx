import type { LucideIcon } from 'lucide-react';
import type { ComponentProps, ReactNode } from 'react';
import { cx } from '../../lib/cx';
import { Icon } from '../Icon/Icon';

export interface StatCardProps extends Omit<ComponentProps<'section'>, 'children'> {
  label: string;
  value: ReactNode;
  icon?: LucideIcon;
  tone?: 'default' | 'danger';
  compact?: boolean;
  children?: ReactNode;
}

export function StatCard({
  label,
  value,
  icon,
  tone = 'default',
  compact = false,
  className,
  children,
  ...props
}: StatCardProps) {
  const valueClass = cx(
    'font-semibold tabular-nums',
    compact ? 'shrink-0 text-[17px] leading-6' : 'text-[22px] leading-[30px]',
    tone === 'danger' ? 'text-fg-danger' : 'text-fg',
  );
  return (
    <section
      {...props}
      aria-label={label}
      className={cx(
        'flex min-w-0 flex-col rounded-lg border border-line bg-surface',
        compact ? 'gap-0 px-3 py-2' : 'gap-0.5 px-4 py-3',
        className,
      )}
    >
      <span className="flex min-w-0 items-center gap-1.5 text-caption text-fg-subtle">
        {icon ? <Icon icon={icon} size={14} /> : null}
        <span className={compact ? 'truncate' : undefined}>{label}</span>
      </span>
      {compact ? (
        <span className="flex min-w-0 items-baseline gap-2">
          <span className={valueClass}>{value}</span>
          {children ? <span className="min-w-0 truncate text-caption text-fg-subtle">{children}</span> : null}
        </span>
      ) : (
        <>
          <span className={valueClass}>{value}</span>
          {children}
        </>
      )}
    </section>
  );
}
