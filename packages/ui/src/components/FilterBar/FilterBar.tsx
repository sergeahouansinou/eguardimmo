import type { ReactNode } from 'react';

export interface FilterBarProps {
  children: ReactNode;
  summary?: ReactNode;
  end?: ReactNode;
}

export function FilterBar({ children, summary, end }: FilterBarProps) {
  return (
    <div className="flex flex-wrap items-center gap-2 border-b border-line px-4 py-3">
      {children}
      {summary || end ? (
        <span className="ml-auto flex flex-wrap items-center gap-2">
          {summary ? <span role="status" className="text-[13px] leading-5 font-medium whitespace-nowrap text-fg-muted">{summary}</span> : null}
          {end}
        </span>
      ) : null}
    </div>
  );
}
