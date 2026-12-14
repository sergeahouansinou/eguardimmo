'use client';

import { Columns3 } from 'lucide-react';
import { cx } from '../../lib/cx';
import { focusRing } from '../../lib/focus';
import { Checkbox } from '../Checkbox/Checkbox';
import { Icon } from '../Icon/Icon';
import { Popover, PopoverContent, PopoverTrigger } from '../Popover/Popover';

export interface ColumnOption {
  value: string;
  label: string;
  locked?: boolean;
}

export interface ColumnsMenuProps {
  columns: readonly ColumnOption[];
  visible: readonly string[];
  onChange: (visible: string[]) => void;
}

export function ColumnsMenu({ columns, visible, onChange }: ColumnsMenuProps) {
  const shown = (column: ColumnOption) => column.locked === true || visible.includes(column.value);
  return (
    <Popover>
      <PopoverTrigger
        aria-label="Colonnes affichées"
        className={cx('inline-flex h-10 shrink-0 items-center gap-1.5 rounded-md border border-line bg-surface px-3 text-body font-medium text-fg-muted hover:bg-muted', focusRing)}
      >
        <Icon icon={Columns3} className="text-fg-subtle" />
        <span className="hidden sm:inline">Colonnes</span>
      </PopoverTrigger>
      <PopoverContent aria-label="Colonnes affichées" className="w-60 gap-1 p-3">
        {columns.map((column) => (
          <Checkbox
            key={column.value}
            label={column.label}
            checked={shown(column)}
            disabled={column.locked}
            onChange={(event) => {
              onChange(columns.filter((item) => (item.value === column.value ? event.target.checked : shown(item))).map((item) => item.value));
            }}
          />
        ))}
      </PopoverContent>
    </Popover>
  );
}
