import type { ReactNode } from 'react';
import { cx } from '../../lib/cx';
import { Breadcrumb } from '../Breadcrumb/Breadcrumb';
import type { BreadcrumbItem } from '../Breadcrumb/Breadcrumb';
import { Anchor } from '../SideNav/Anchor';
import type { LinkComponent } from '../SideNav/types';

export interface PageHeaderProps {
  title: ReactNode;
  count?: number | undefined;
  subtitle?: ReactNode;
  breadcrumb?: readonly BreadcrumbItem[];
  Link?: LinkComponent;
  actions?: ReactNode;
  className?: string;
}

export function PageHeader({ title, count, subtitle, breadcrumb, Link = Anchor, actions, className }: PageHeaderProps) {
  return (
    <div className={cx('flex min-w-0 flex-col gap-3.5', className)}>
      {breadcrumb ? <Breadcrumb items={breadcrumb} Link={Link} /> : null}
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div className="min-w-0">
          <h1 className="flex flex-wrap items-center gap-2.5 text-[24px] leading-8 font-semibold text-fg">
            {title}
            {count === undefined ? null : (
              <span className="inline-flex h-[22px] min-w-7 items-center justify-center rounded-full bg-muted px-1.5 text-[13px] leading-4 font-semibold text-fg-muted tabular-nums">
                {count}
              </span>
            )}
          </h1>
          {subtitle ? <p className="mt-0.5 max-w-[760px] text-body text-fg-muted">{subtitle}</p> : null}
        </div>
        {actions ? <div className="flex flex-wrap items-center gap-2 [&_a]:min-h-9 [&_button]:min-h-9">{actions}</div> : null}
      </div>
    </div>
  );
}
