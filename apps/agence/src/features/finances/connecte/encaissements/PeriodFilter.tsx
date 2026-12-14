"use client";

import { Chip, DateRangeField, FilterButton, Switch } from "@eguardimmo/ui";
import { periodOf } from "./filters";
import type { CollectionFilters } from "./filters";
import { PERIOD_PRESETS, PRESET_LABELS, periodError, periodName, previousPeriod } from "./period";

export function PeriodFilter({ filters, todayIso, onChange }: { filters: CollectionFilters; todayIso: string; onChange: (changes: Partial<CollectionFilters>) => void }) {
  const period = periodOf(filters, todayIso);
  const custom = filters.preset === "custom";
  const shown = custom ? { from: filters.from, to: filters.to } : period;
  const error = custom ? periodError(shown) : null;

  return (
    <FilterButton label="Période" value={periodName(period)}>
      <div role="group" aria-label="Raccourcis" className="flex flex-wrap gap-1.5">
        {PERIOD_PRESETS.map((preset) => (
          <Chip key={preset} pressed={filters.preset === preset} onClick={() => { onChange({ preset, from: preset === "custom" ? period.from : "", to: preset === "custom" ? period.to : "" }); }}>
            {PRESET_LABELS[preset]}
          </Chip>
        ))}
      </div>
      <DateRangeField
        legend="Dates de réception"
        from={shown.from}
        to={shown.to}
        onFromChange={(from) => { onChange({ preset: "custom", from, to: shown.to }); }}
        onToChange={(to) => { onChange({ preset: "custom", from: shown.from, to }); }}
        {...(error === null ? {} : { error })}
      />
      <Switch label={`Comparer avec : ${periodName(previousPeriod(period))}`} checked={filters.compare} onCheckedChange={(compare) => { onChange({ compare }); }} />
    </FilterButton>
  );
}
