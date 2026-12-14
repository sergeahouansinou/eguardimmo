'use client';

import { ColumnsMenu, DateRangeField, FilterBar, FilterButton, FilterOptions, ListSearch } from '@eguardimmo/ui';
import { Activity, Box, CalendarDays, SlidersHorizontal, UserRound } from 'lucide-react';
import { plural } from '../../biens/lib/text';
import { useOrgMembers, useOrgTimezone } from '../../orgapi/hooks';
import { zoneLabel } from '../../orgapi/zone';
import { rangeIssue } from '../filters';
import { typeBadge } from '../labels';
import { ACTIVITY_TYPES, SEARCH_FIELDS } from '../model';
import type { SearchField } from '../model';
import { COLUMNS, CUSTOM_PERIOD, DEFAULT_CRITERIA, PERIOD_OPTIONS, toFilters } from './criteria';
import type { Criteria } from './criteria';
import { OBJECT_TYPES } from './format';

const FIELD_LABELS: Readonly<Record<SearchField, string>> = { all: 'Tout', action: 'Action', object: 'Objet', actor: 'Collaborateur' };
const FIELDS = SEARCH_FIELDS.map((value) => ({ value, label: FIELD_LABELS[value] }));
const TYPE_OPTIONS = ACTIVITY_TYPES.map((value) => ({ value, label: typeBadge[value].label }));

export interface AgencyJournalFiltersProps {
  criteria: Criteria;
  onChange: (patch: Partial<Criteria>) => void;
  total: number | undefined;
  columns: readonly string[];
  onColumnsChange: (columns: string[]) => void;
}

export function AgencyJournalFilters({ criteria, onChange, total, columns, onColumnsChange }: AgencyJournalFiltersProps) {
  const members = useOrgMembers();
  const timezone = useOrgTimezone();
  const people = (members.data?.choices ?? []).map((choice) => ({ value: choice.userId, label: choice.name }));
  const custom = criteria.period === CUSTOM_PERIOD;
  const bounds = toFilters(criteria, '', '2000-01-01');
  const issue = custom ? rangeIssue(bounds.from, bounds.to) : null;
  const setDates = (from: string, to: string) => {
    onChange(from === '' && to === '' ? { period: DEFAULT_CRITERIA.period, from, to } : { period: CUSTOM_PERIOD, from, to });
  };

  return (
    <>
      <div className="flex flex-wrap items-center gap-2 px-4 pt-3">
        <ListSearch
          label="Rechercher dans le journal"
          placeholder="Action, objet, détail…"
          value={criteria.q}
          onChange={(q) => { onChange({ q: q.slice(0, 100) }); }}
          fields={FIELDS}
          field={criteria.field}
          onFieldChange={(next) => { onChange({ field: SEARCH_FIELDS.find((field) => field === next) ?? 'all' }); }}
        />
      </div>
      <FilterBar summary={total === undefined ? null : plural(total, 'résultat')} end={<ColumnsMenu columns={COLUMNS} visible={columns} onChange={onColumnsChange} />}>
        <FilterButton label="Période" icon={CalendarDays} value={custom ? 'Personnalisée' : PERIOD_OPTIONS.find((item) => item.value === criteria.period)?.label}>
          <FilterOptions
            label="Période"
            single
            options={PERIOD_OPTIONS}
            selected={[criteria.period]}
            onChange={(next) => {
              const chosen = next[0];
              onChange({ period: chosen === '30' || chosen === '90' || chosen === 'all' ? chosen : DEFAULT_CRITERIA.period, from: '', to: '' });
            }}
          />
        </FilterButton>
        <FilterButton label="Collaborateur" icon={UserRound} value={people.find((item) => item.value === criteria.actor)?.label} onClear={() => { onChange({ actor: null }); }}>
          <FilterOptions label="Collaborateur" single options={people} selected={criteria.actor ? [criteria.actor] : []} onChange={(next) => { onChange({ actor: next[0] ?? null }); }} />
        </FilterButton>
        <FilterButton label="Type d’action" icon={Activity} value={criteria.type ? typeBadge[criteria.type].label : undefined} onClear={() => { onChange({ type: null }); }}>
          <FilterOptions label="Type d’action" single options={TYPE_OPTIONS} selected={criteria.type ? [criteria.type] : []} onChange={(next) => { onChange({ type: ACTIVITY_TYPES.find((type) => type === next[0]) ?? null }); }} />
        </FilterButton>
        <FilterButton label="Objet" icon={Box} value={OBJECT_TYPES.find((item) => item.value === criteria.objectType)?.label} onClear={() => { onChange({ objectType: null }); }}>
          <FilterOptions label="Objet" single options={OBJECT_TYPES} selected={criteria.objectType ? [criteria.objectType] : []} onChange={(next) => { onChange({ objectType: next[0] ?? null }); }} />
        </FilterButton>
        <FilterButton label="Plus de filtres" icon={SlidersHorizontal} count={custom ? 1 : undefined} onClear={() => { setDates('', ''); }}>
          <DateRangeField
            legend="Dates précises"
            fromLabel="Du (inclus)"
            toLabel="Au (inclus)"
            from={criteria.from}
            to={criteria.to}
            onFromChange={(from) => { setDates(from, criteria.to); }}
            onToChange={(to) => { setDates(criteria.from, to); }}
            {...(timezone.data === undefined ? {} : { hint: `Heures affichées : ${zoneLabel(timezone.data)}` })}
            {...(issue === null ? {} : { error: issue })}
          />
        </FilterButton>
      </FilterBar>
    </>
  );
}
