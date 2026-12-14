'use client';

import { DateRangeField, FilterButton, FilterOptions, FilterTokens, ListSearch } from '@eguardimmo/ui';
import type { FilterToken } from '@eguardimmo/ui';
import { Activity, Building2, CalendarDays, House, SlidersHorizontal, UserRound } from 'lucide-react';
import { formatDateFr } from '../kit/dates';
import { TENANT_STATES } from './api/schemas';
import type { TenantPage } from './api/schemas';
import { LETTINGS, SEARCH_IN, TENANT_KINDS } from './criteria';
import type { SearchIn, TenantCriteria } from './criteria';
import { DebtFilter, debtAgeLabel, debtLevelLabel, followUpLabel } from './DebtFilter';
import { letting, tenantKind } from './format';

const searchLabel: Record<SearchIn, string> = { all: 'Tout', name: 'Nom', email: 'E-mail', phone: 'Téléphone', property: 'Bien' };

export const stateLabel: Record<(typeof TENANT_STATES)[number], string> = {
  up_to_date: 'À jour',
  unpaid: 'En impayé',
  notice: 'Préavis donné',
  upcoming: 'Entrée à venir',
  former: 'Ancien locataire',
  without_lease: 'Sans bail',
};

export interface TenantsFiltersProps {
  criteria: TenantCriteria;
  facets: TenantPage['facets'] | undefined;
  total: number;
  onChange: (patch: Partial<TenantCriteria>) => void;
}

export function TenantSearch({ criteria, onChange }: Pick<TenantsFiltersProps, 'criteria' | 'onChange'>) {
  return (
    <ListSearch
      label="Rechercher un locataire"
      placeholder="Nom, e-mail, téléphone, bien…"
      value={criteria.search}
      onChange={(search) => { onChange({ search }); }}
      fields={SEARCH_IN.map((value) => ({ value, label: searchLabel[value] }))}
      field={criteria.searchIn}
      onFieldChange={(field) => { onChange({ searchIn: SEARCH_IN.find((value) => value === field) ?? 'all' }); }}
    />
  );
}

export function TenantsFilters({ criteria, facets, total, onChange }: TenantsFiltersProps) {
  const property = facets?.properties.find((option) => option.id === criteria.property)?.label;
  const mandant = facets?.mandants.find((option) => option.id === criteria.mandant)?.label;
  return (
    <>
      <TenantSearch criteria={criteria} onChange={onChange} />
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
      <FilterButton label="Type de location" icon={House} value={criteria.letting ? letting[criteria.letting] : undefined} onClear={() => { onChange({ letting: null }); }}>
        <FilterOptions
          single
          label="Location"
          options={LETTINGS.map((value) => ({ value, label: letting[value] }))}
          selected={criteria.letting ? [criteria.letting] : []}
          onChange={(selected) => { onChange({ letting: LETTINGS.find((value) => value === selected[0]) ?? null }); }}
        />
      </FilterButton>
      <FilterButton label="Mandant" icon={UserRound} value={mandant} onClear={() => { onChange({ mandant: null }); }}>
        {facets && facets.mandants.length > 0 ? (
          <FilterOptions
            single
            label="Mandant"
            options={facets.mandants.map((option) => ({ value: option.id, label: option.label }))}
            selected={criteria.mandant ? [criteria.mandant] : []}
            onChange={([id]) => { onChange({ mandant: id ?? null }); }}
          />
        ) : (
          <p className="text-caption text-fg-subtle">Aucun mandant à proposer.</p>
        )}
      </FilterButton>
      <FilterButton label="Situation" icon={Activity} value={criteria.situation ? stateLabel[criteria.situation] : undefined} onClear={() => { onChange({ situation: null }); }}>
        <FilterOptions
          single
          label="Situation"
          options={TENANT_STATES.map((value) => ({ value, label: stateLabel[value] }))}
          selected={criteria.situation ? [criteria.situation] : []}
          onChange={(selected) => { onChange({ situation: TENANT_STATES.find((value) => value === selected[0]) ?? null }); }}
        />
      </FilterButton>
      <DebtFilter criteria={criteria} facets={facets?.debt} total={total} onChange={onChange} />
      <FilterButton label="Entrée dans les lieux" icon={CalendarDays} count={[criteria.sinceFrom, criteria.sinceTo].filter(Boolean).length} onClear={() => { onChange({ sinceFrom: '', sinceTo: '' }); }}>
        <DateRangeField
          legend="Entrée entre"
          from={criteria.sinceFrom}
          to={criteria.sinceTo}
          onFromChange={(sinceFrom) => { onChange({ sinceFrom }); }}
          onToChange={(sinceTo) => { onChange({ sinceTo }); }}
        />
      </FilterButton>
      <FilterButton label="Plus de filtres" icon={SlidersHorizontal} count={criteria.kind ? 1 : 0} onClear={() => { onChange({ kind: null }); }}>
        <FilterOptions
          single
          label="Type de locataire"
          options={TENANT_KINDS.map((value) => ({ value, label: tenantKind[value] }))}
          selected={criteria.kind ? [criteria.kind] : []}
          onChange={(selected) => { onChange({ kind: TENANT_KINDS.find((value) => value === selected[0]) ?? null }); }}
        />
      </FilterButton>
    </>
  );
}

export function TenantsTokens({ criteria, facets, onChange, onClearAll }: Omit<TenantsFiltersProps, 'total'> & { onClearAll: () => void }) {
  const tokens: FilterToken[] = [];
  const add = (id: string, label: string, value: string, patch: Partial<TenantCriteria>) => {
    tokens.push({ id, label, value, onRemove: () => { onChange(patch); } });
  };

  if (criteria.property) add('property', 'Bien', facets?.properties.find((option) => option.id === criteria.property)?.label ?? 'Immeuble', { property: null });
  if (criteria.letting) add('letting', 'Location', letting[criteria.letting], { letting: null });
  if (criteria.mandant) add('mandant', 'Mandant', facets?.mandants.find((option) => option.id === criteria.mandant)?.label ?? 'Mandant', { mandant: null });
  if (criteria.situation) add('situation', 'Situation', stateLabel[criteria.situation], { situation: null });
  if (criteria.debt) add('debt', 'Dette', debtLevelLabel[criteria.debt], { debt: null });
  if (criteria.amountMin) add('amountMin', 'Dette de', criteria.amountMin, { amountMin: '' });
  if (criteria.amountMax) add('amountMax', 'Dette jusqu’à', criteria.amountMax, { amountMax: '' });
  if (criteria.age) add('age', 'Ancienneté', debtAgeLabel[criteria.age], { age: null });
  if (criteria.followUp) add('followUp', 'Suivi', followUpLabel[criteria.followUp], { followUp: null });
  if (criteria.sinceFrom) add('sinceFrom', 'Entrée depuis', formatDateFr(criteria.sinceFrom), { sinceFrom: '' });
  if (criteria.sinceTo) add('sinceTo', 'Entrée avant', formatDateFr(criteria.sinceTo), { sinceTo: '' });
  if (criteria.kind) add('kind', 'Type', tenantKind[criteria.kind], { kind: null });

  return <FilterTokens tokens={tokens} onClearAll={onClearAll} />;
}
