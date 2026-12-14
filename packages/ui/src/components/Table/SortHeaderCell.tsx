'use client';

import { ArrowDown, ArrowUp, ArrowUpDown } from 'lucide-react';
import type { ComponentProps } from 'react';
import { cx } from '../../lib/cx';
import { focusRing } from '../../lib/focus';
import { Icon } from '../Icon/Icon';
import { TableHeaderCell } from './Table';

export type SortDirection = 'asc' | 'desc';

export interface SortHeaderCellProps extends ComponentProps<'th'> {
  sort: SortDirection | null;
  onSort: () => void;
  numeric?: boolean;
}

const ICONS = { asc: ArrowUp, desc: ArrowDown } as const;
const ARIA = { asc: 'ascending', desc: 'descending' } as const;

export function SortHeaderCell({ sort, onSort, numeric = false, children, className, ...props }: SortHeaderCellProps) {
  return (
    <TableHeaderCell {...props} numeric={numeric} aria-sort={sort === null ? 'none' : ARIA[sort]} className={className}>
      <button
        type="button"
        onClick={onSort}
        className={cx('inline-flex min-h-6 items-center gap-1 rounded-sm font-[inherit]', sort !== null && 'text-action-on-subtle', focusRing)}
      >
        {children}
        <Icon icon={sort === null ? ArrowUpDown : ICONS[sort]} size={14} className={sort === null ? 'text-fg-disabled' : undefined} />
      </button>
    </TableHeaderCell>
  );
}
