'use client';

import { FilterButton, FilterOptions, FilterTokens, ListSearch } from '@eguardimmo/ui';
import type { FilterOption } from '@eguardimmo/ui';
import { CircleAlert, KeyRound, MapPin, SlidersHorizontal, Tag, User, UserRound } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import type { PortfolioPage } from './api/schemas';
import { SEARCH_FIELDS, criteriaSchema } from './criteria';
import type { Criteria } from './criteria';

const FIELD_LABELS: Record<(typeof SEARCH_FIELDS)[number], string> = {
  all: 'Tout',
  unit: 'Lot',
  address: 'Adresse',
  tenant: 'Locataire',
  reference: 'Référence',
};

type FilterKey = 'letting' | 'unitType' | 'city' | 'mandant' | 'tenant' | 'debt' | 'property';

interface FilterDefinition {
  key: FilterKey;
  label: string;
  group: string;
  icon: LucideIcon;
  options: (facets: PortfolioPage['facets']) => FilterOption[];
}

const choices = (items: readonly { id: string; label: string }[]): FilterOption[] => items.map((item) => ({ value: item.id, label: item.label }));

const FILTERS: readonly FilterDefinition[] = [
  { key: 'letting', label: 'Type de location', group: 'Location', icon: KeyRound, options: () => [{ value: 'unfurnished', label: 'Vide' }, { value: 'furnished', label: 'Meublé' }] },
  { key: 'unitType', label: 'Type de bien', group: 'Type', icon: Tag, options: (facets) => choices(facets.unit_types) },
  { key: 'city', label: 'Ville', group: 'Ville', icon: MapPin, options: (facets) => facets.cities.map((city) => ({ value: city, label: city })) },
  { key: 'mandant', label: 'Mandant', group: 'Mandant', icon: UserRound, options: (facets) => choices(facets.mandants) },
  { key: 'tenant', label: 'Locataire', group: 'Locataire', icon: User, options: (facets) => choices(facets.tenants) },
  { key: 'debt', label: 'Dette', group: 'Dette', icon: CircleAlert, options: () => [{ value: '1', label: 'Avec dette' }, { value: '0', label: 'Sans dette' }] },
  { key: 'property', label: 'Plus de filtres', group: 'Immeuble ou site', icon: SlidersHorizontal, options: (facets) => choices(facets.properties) },
];

const patchOf = (criteria: Criteria, key: FilterKey, value: string): Partial<Criteria> => ({ [key]: criteriaSchema.parse({ ...criteria, [key]: value })[key] });

export interface FiltersProps {
  criteria: Criteria;
  facets: PortfolioPage['facets'] | undefined;
  onChange: (patch: Partial<Criteria>) => void;
}

export function PortfolioSearchAndFilters({ criteria, facets, onChange }: FiltersProps) {
  return (
    <>
      <ListSearch
        label="Rechercher un bien"
        placeholder="Lot, adresse, locataire, référence…"
        value={criteria.q}
        onChange={(q) => { onChange({ q }); }}
        fields={SEARCH_FIELDS.map((field) => ({ value: field, label: FIELD_LABELS[field] }))}
        field={criteria.searchIn}
        onFieldChange={(searchIn) => { onChange({ searchIn: criteriaSchema.parse({ ...criteria, searchIn }).searchIn }); }}
      />
      {facets
        ? FILTERS.map((filter) => {
            const options = filter.options(facets);
            const selected = criteria[filter.key];
            return (
              <FilterButton
                key={filter.key}
                label={filter.label}
                icon={filter.icon}
                value={options.find((option) => option.value === selected)?.label}
                onClear={() => { onChange(patchOf(criteria, filter.key, '')); }}
              >
                <FilterOptions
                  label={filter.group}
                  single
                  options={options}
                  selected={selected === '' ? [] : [selected]}
                  onChange={(next) => { onChange(patchOf(criteria, filter.key, next[0] ?? '')); }}
                />
              </FilterButton>
            );
          })
        : null}
    </>
  );
}

export function PortfolioTokens({ criteria, facets, onChange, onClearAll }: FiltersProps & { onClearAll: () => void }) {
  const tokens = facets
    ? FILTERS.filter((filter) => criteria[filter.key] !== '').map((filter) => ({
        id: filter.key,
        label: filter.group,
        value: filter.options(facets).find((option) => option.value === criteria[filter.key])?.label ?? 'valeur indisponible',
        onRemove: () => { onChange(patchOf(criteria, filter.key, '')); },
      }))
    : [];
  return <FilterTokens tokens={tokens} onClearAll={onClearAll} />;
}
