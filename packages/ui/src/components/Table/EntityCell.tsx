import type { ReactNode } from 'react';
import { cx } from '../../lib/cx';

export interface EntityCellProps {
  media?: ReactNode;
  title: ReactNode;
  subtitle?: ReactNode;
  className?: string;
}

export function EntityCell({ media, title, subtitle, className }: EntityCellProps) {
  return (
    <span className={cx('flex max-w-[280px] min-w-0 items-center gap-3', className)}>
      {media}
      <span className="flex min-w-0 flex-col">
        <b className="truncate text-body font-semibold text-fg">{title}</b>
        {subtitle ? <span className="truncate text-caption font-normal text-fg-subtle">{subtitle}</span> : null}
      </span>
    </span>
  );
}
