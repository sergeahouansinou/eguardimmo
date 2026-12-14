'use client';

import { DateRangeField, FilterButton, FilterOptions, FilterTokens, ListSearch } from '@eguardimmo/ui';
import type { FilterToken } from '@eguardimmo/ui';
import { Activity, Building2, CalendarDays } from 'lucide-react';
import { formatDateFr } from '../../locataires/kit/dates';
import { REGISTER_SEARCH_IN, REGISTER_STATES } from './register';
import type { RegisterCriteria, RegisterPage } from './register';
import { registerStateLabel } from './registerView';

const searchLabel: Readonly<Record<(typeof REGISTER_SEARCH_IN)[number], string>> = { all: 'Tout', tenant: 'Locataire', property: 'Bien', insurer: 'Assureur' };

export interface InsuranceFiltersProps {
  criteria: RegisterCriteria;
  facets: RegisterPage['facets'] | undefined;
  onChange: (patch: Partial<RegisterCriteria>) => void;
}

export function InsuranceFilters({ criteria, facets, onChange }: InsuranceFiltersProps) {
  const property = facets?.properties.find((option) => option.id === criteria.property)?.label;
  return (
    <>
      <ListSearch
        label="Rechercher une assurance"
        placeholder="Locataire, bien, assureur…"
        value={criteria.search}
        onChange={(search) => { onChange({ search }); }}
        fields={REGISTER_SEARCH_IN.map((value) => ({ value, label: searchLabel[value] }))}
        field={criteria.searchIn}
        onFieldChange={(field) => { onChange({ searchIn: REGISTER_SEARCH_IN.find((value) => value === field) ?? 'all' }); }}
      />
      <FilterButton label="État" icon={Activity} value={criteria.state ? registerStateLabel[criteria.state] : undefined} onClear={() => { onChange({ state: null }); }}>
        <FilterOptions
          single
          label="État"
          options={REGISTER_STATES.map((value) => ({ value, label: registerStateLabel[value] }))}
          selected={criteria.state ? [criteria.state] : []}
          onChange={(selected) => { onChange({ state: REGISTER_STATES.find((value) => value === selected[0]) ?? null }); }}
        />
      </FilterButton>
      <FilterButton label="Échéance" icon={CalendarDays} count={[criteria.endsFrom, criteria.endsTo].filter(Boolean).length} onClear={() => { onChange({ endsFrom: '', endsTo: '' }); }}>
        <DateRangeField
          legend="Échéance entre"
          from={criteria.endsFrom}
          to={criteria.endsTo}
          onFromChange={(endsFrom) => { onChange({ endsFrom }); }}
          onToChange={(endsTo) => { onChange({ endsTo }); }}
        />
      </FilterButton>
      <FilterButton label="Bien ou adresse" icon={Building2} value={property} onClear={() => { onChange({ property: null }); }}>
        {facets && facets.properties.length > 0 ? (
          <FilterOptions
            single
            label="Immeuble"
            options={facets.properties.map((option) => ({ value: option.id, label: option.label }))}
            selected={criteria.property ? [criteria.property] : []}
            onChange={([id]) => { onChange({ property: id ?? null }); }}
          />
        ) : (
          <p className="text-caption text-fg-subtle">Aucun immeuble à proposer.</p>
        )}
      </FilterButton>
    </>
  );
}

export function InsuranceTokens({ criteria, facets, onChange, onClearAll }: InsuranceFiltersProps & { onClearAll: () => void }) {
  const tokens: FilterToken[] = [];
  const add = (id: string, label: string, value: string, patch: Partial<RegisterCriteria>) => {
    tokens.push({ id, label, value, onRemove: () => { onChange(patch); } });
  };
  if (criteria.state) add('state', 'État', registerStateLabel[criteria.state], { state: null });
  if (criteria.endsFrom) add('endsFrom', 'Échéance depuis', formatDateFr(criteria.endsFrom), { endsFrom: '' });
  if (criteria.endsTo) add('endsTo', 'Échéance jusqu’au', formatDateFr(criteria.endsTo), { endsTo: '' });
  if (criteria.property) add('property', 'Bien', facets?.properties.find((option) => option.id === criteria.property)?.label ?? 'Immeuble', { property: null });
  return <FilterTokens tokens={tokens} onClearAll={onClearAll} />;
}
