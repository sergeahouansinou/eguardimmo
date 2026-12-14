'use client';

import { useState } from 'react';
import { Checkbox } from '../Checkbox/Checkbox';
import { TableCell, TableHeaderCell } from './Table';

export type SelectionState = 'none' | 'some' | 'all';

export interface Selection {
  selectedIds: string[];
  state: SelectionState;
  isSelected: (id: string) => boolean;
  toggle: (id: string) => void;
  toggleAll: () => void;
  clear: () => void;
}

export function useSelection(visibleIds: readonly string[]): Selection {
  const [chosen, setChosen] = useState<ReadonlySet<string>>(new Set());
  const selectedIds = visibleIds.filter((id) => chosen.has(id));
  const state: SelectionState = selectedIds.length === 0 ? 'none' : selectedIds.length === visibleIds.length ? 'all' : 'some';
  return {
    selectedIds,
    state,
    isSelected: (id) => chosen.has(id),
    toggle: (id) => {
      setChosen((current) => {
        const next = new Set(current);
        if (!next.delete(id)) next.add(id);
        return next;
      });
    },
    toggleAll: () => { setChosen(new Set(state === 'all' ? [] : visibleIds)); },
    clear: () => { setChosen(new Set()); },
  };
}

export function SelectAllCell({ state, onToggle, label = 'Tout sélectionner' }: { state: SelectionState; onToggle: () => void; label?: string }) {
  return (
    <TableHeaderCell className="w-11 pr-1 pl-3.5">
      <Checkbox
        label={label}
        hideLabel
        checked={state === 'all'}
        ref={(input) => {
          if (input) input.indeterminate = state === 'some';
        }}
        onChange={onToggle}
      />
    </TableHeaderCell>
  );
}

export function SelectCell({ checked, onToggle, label }: { checked: boolean; onToggle: () => void; label: string }) {
  return (
    <TableCell className="w-11 pr-1 pl-3.5">
      <Checkbox label={label} hideLabel checked={checked} onChange={onToggle} />
    </TableCell>
  );
}
