'use client';

import { FilterButton, FilterOptions } from '@eguardimmo/ui';
import type { LucideIcon } from 'lucide-react';

export interface Choice {
  id: string;
  label: string;
}

export function ChoiceFilter({ label, icon, choices, value, empty, onChange }: {
  label: string;
  icon: LucideIcon;
  choices: readonly Choice[];
  value: string;
  empty: string;
  onChange: (value: string) => void;
}) {
  const current = value === '' ? undefined : (choices.find((choice) => choice.id === value)?.label ?? label);
  return (
    <FilterButton label={label} icon={icon} value={current} onClear={() => { onChange(''); }}>
      {choices.length === 0 ? (
        <p className="text-body text-fg-subtle">{empty}</p>
      ) : (
        <FilterOptions label={label} single options={choices.map((choice) => ({ value: choice.id, label: choice.label }))} selected={value === '' ? [] : [value]} onChange={(selected) => { onChange(selected[0] ?? ''); }} />
      )}
    </FilterButton>
  );
}
