'use client';

import { createContext, use, useLayoutEffect, useRef, useState } from 'react';
import type { ComponentProps, RefObject } from 'react';
import { cx } from '../../lib/cx';

export type TableDensity = 'compact' | 'list';

const DensityContext = createContext<TableDensity>('compact');

export const useTableDensity = (): TableDensity => use(DensityContext);

function useFitsWidth(wrapper: RefObject<HTMLDivElement | null>, table: RefObject<HTMLTableElement | null>): boolean {
  const [fits, setFits] = useState(false);
  useLayoutEffect(() => {
    const box = wrapper.current;
    const grid = table.current;
    if (!box || !grid) return;
    const measure = () => { setFits(grid.offsetWidth <= box.clientWidth); };
    measure();
    if (typeof ResizeObserver === 'undefined') return;
    const observer = new ResizeObserver(measure);
    observer.observe(box);
    observer.observe(grid);
    return () => { observer.disconnect(); };
  }, [wrapper, table]);
  return fits;
}

export function Table({ className, scrollLabel, density = 'compact', ...props }: ComponentProps<'table'> & { scrollLabel?: string; density?: TableDensity }) {
  const wrapper = useRef<HTMLDivElement>(null);
  const table = useRef<HTMLTableElement>(null);
  const fits = useFitsWidth(wrapper, table);
  const scroll = scrollLabel === undefined ? {} : { role: 'region', 'aria-label': scrollLabel, tabIndex: 0 };
  return (
    <div
      {...scroll}
      ref={wrapper}
      data-sticky={fits ? 'true' : undefined}
      className={cx(
        'group/table relative min-w-0 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus',
        fits ? 'overflow-x-clip' : 'overflow-x-auto',
      )}
    >
      <DensityContext value={density}>
        <table {...props} ref={table} className={cx('w-full border-collapse text-body text-fg-muted', className)} />
      </DensityContext>
    </div>
  );
}

export function TableHead(props: ComponentProps<'thead'>) {
  return <thead {...props} />;
}

export function TableBody(props: ComponentProps<'tbody'>) {
  return <tbody {...props} />;
}

export function TableRow({ selected = false, total = false, className, ...props }: ComponentProps<'tr'> & { selected?: boolean; total?: boolean }) {
  const list = useTableDensity() === 'list';
  return (
    <tr
      {...props}
      data-selected={selected ? true : undefined}
      className={cx(
        'border-b border-line last:border-b-0',
        selected && 'bg-action-subtle',
        total && 'border-t bg-page font-semibold text-fg',
        list && !selected && !total && 'hover:bg-muted/50',
        className,
      )}
    />
  );
}

export function TableHeaderCell({
  numeric = false,
  className,
  ...props
}: ComponentProps<'th'> & { numeric?: boolean }) {
  const list = useTableDensity() === 'list';
  return (
    <th
      scope="col"
      {...props}
      className={cx(
        'border-b border-line px-2 text-caption whitespace-nowrap',
        list ? 'h-10 bg-page font-semibold text-fg-muted' : 'h-7 font-medium text-fg-subtle',
        'group-data-[sticky=true]/table:sticky group-data-[sticky=true]/table:top-[var(--table-sticky-top,0px)] group-data-[sticky=true]/table:z-[1] group-data-[sticky=true]/table:shadow-[inset_0_-1px_0_var(--color-line)]',
        list ? 'group-data-[sticky=true]/table:bg-page' : 'group-data-[sticky=true]/table:bg-surface',
        numeric ? 'text-right' : 'text-left',
        className,
      )}
    />
  );
}

export function TableCell({
  numeric = false,
  strong = false,
  className,
  ...props
}: ComponentProps<'td'> & { numeric?: boolean; strong?: boolean }) {
  const list = useTableDensity() === 'list';
  return (
    <td
      {...props}
      className={cx(
        list ? 'h-14' : 'h-9',
        'px-2 whitespace-nowrap [&_a]:min-h-6 [&_a]:py-1.5',
        numeric && 'text-right tabular-nums',
        strong && 'font-medium text-fg',
        className,
      )}
    />
  );
}
