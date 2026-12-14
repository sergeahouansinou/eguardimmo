'use client';

import { useEffect, useRef, useState } from 'react';
import type { ReactNode } from 'react';
import { cx } from '../../lib/cx';

export interface CollapsingHeaderProps {
  header: ReactNode;
  bar: ReactNode;
  children: ReactNode;
  className?: string;
}

const SHELL_TOP_PX = 60;

export function CollapsingHeader({ header, bar, children, className }: CollapsingHeaderProps) {
  const sentinel = useRef<HTMLDivElement>(null);
  const [collapsed, setCollapsed] = useState(false);

  useEffect(() => {
    const mark = sentinel.current;
    if (!mark || typeof IntersectionObserver === 'undefined') return;
    const observer = new IntersectionObserver(
      (entries) => {
        const entry = entries.at(-1);
        if (entry) setCollapsed(!entry.isIntersecting && entry.boundingClientRect.top < SHELL_TOP_PX);
      },
      { rootMargin: `-${String(SHELL_TOP_PX)}px 0px 0px 0px` },
    );
    observer.observe(mark);
    return () => { observer.disconnect(); };
  }, []);

  return (
    <div className={cx('flex min-w-0 flex-col', collapsed && '[--table-sticky-top:calc(var(--shell-top,3.5rem)+3.25rem)]', className)}>
      {header}
      <div ref={sentinel} aria-hidden="true" />
      <div className="sticky top-[var(--shell-top,3.5rem)] z-20 h-0">
        {collapsed ? (
          <div className="flex h-13 items-center gap-3 overflow-x-auto border-b border-line bg-page whitespace-nowrap">{bar}</div>
        ) : null}
      </div>
      <div className="mt-3.5 flex min-w-0 flex-col gap-3.5">{children}</div>
    </div>
  );
}
