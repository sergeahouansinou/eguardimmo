import { Check } from 'lucide-react';
import type { ReactNode } from 'react';
import { Button } from '../Button/Button';
import { Icon } from '../Icon/Icon';

export interface SelectionBarProps {
  count: number;
  summary?: ReactNode;
  onClear: () => void;
  children?: ReactNode;
}

export function SelectionBar({ count, summary, onClear, children }: SelectionBarProps) {
  if (count === 0) return null;
  return (
    <div role="region" aria-label="Actions groupées" className="flex flex-wrap items-center gap-2 bg-nav px-4 py-2 text-body font-semibold text-nav-fg">
      <span aria-hidden="true" className="inline-flex size-[18px] shrink-0 items-center justify-center rounded-xs bg-accent text-on-accent">
        <Icon icon={Check} size={14} />
      </span>
      <span role="status" className="whitespace-nowrap">{`${String(count)} ${count > 1 ? 'sélectionnés' : 'sélectionné'}`}</span>
      {summary ? <span className="font-normal whitespace-nowrap">{summary}</span> : null}
      {children}
      <Button variant="ghost" size="sm" onClick={onClear} className="ml-auto text-nav-fg! hover:bg-nav-fg/10!">
        Désélectionner
      </Button>
    </div>
  );
}
