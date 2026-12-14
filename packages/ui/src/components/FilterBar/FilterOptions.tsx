'use client';

import { Checkbox } from '../Checkbox/Checkbox';

export interface FilterOption {
  value: string;
  label: string;
  count?: number;
}

export interface FilterOptionsProps {
  label: string;
  options: readonly FilterOption[];
  selected: readonly string[];
  onChange: (selected: string[]) => void;
  single?: boolean;
}

export function FilterOptions({ label, options, selected, onChange, single = false }: FilterOptionsProps) {
  return (
    <fieldset className="flex min-w-0 flex-col gap-1 border-0 p-0">
      <legend className="mb-1 p-0 text-caption font-semibold tracking-[0.04em] text-fg-muted uppercase">{label}</legend>
      {options.map((option) => (
        <span key={option.value} className="flex min-h-8 items-center justify-between gap-2">
          <Checkbox
            label={option.label}
            checked={selected.includes(option.value)}
            onChange={(event) => {
              if (!event.target.checked) onChange(selected.filter((value) => value !== option.value));
              else onChange(single ? [option.value] : [...selected, option.value]);
            }}
          />
          {option.count === undefined ? null : <span className="text-caption font-normal text-fg-subtle tabular-nums">{option.count}</span>}
        </span>
      ))}
    </fieldset>
  );
}
