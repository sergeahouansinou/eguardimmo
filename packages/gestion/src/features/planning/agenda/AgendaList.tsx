'use client';

import { NoRows } from '../../locataires/kit';
import { fullDayLabel } from './calendar';
import { ItemLink } from './DayCells';
import type { AgendaItem } from './items';

export interface AgendaListProps {
  days: readonly string[];
  items: ReadonlyMap<string, readonly AgendaItem[]>;
  loading: boolean;
}

export function AgendaList({ days, items, loading }: AgendaListProps) {
  const filled = days.filter((day) => (items.get(day) ?? []).length > 0);
  if (filled.length === 0) return loading ? null : <NoRows>Rien de prévu sur cette période.</NoRows>;
  return (
    <ol aria-label="Événements de la période" className="flex flex-col gap-3">
      {filled.map((day) => (
        <li key={day} className="flex flex-col gap-1 rounded-md border border-line bg-surface p-2">
          <h3 className="text-body-strong"><time dateTime={day}>{fullDayLabel(day)}</time></h3>
          <ul className="flex flex-col gap-0.5">
            {(items.get(day) ?? []).map((item) => (
              <ItemLink key={item.key} item={item} view="jour" hiddenOnWide={false} />
            ))}
          </ul>
        </li>
      ))}
    </ol>
  );
}
