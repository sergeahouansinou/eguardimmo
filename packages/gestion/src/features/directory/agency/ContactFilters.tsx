'use client';

import { FilterButton, FilterOptions, FilterTokens, ListSearch } from '@eguardimmo/ui';
import type { FilterToken } from '@eguardimmo/ui';
import { Briefcase, Building2, SlidersHorizontal, Tag } from 'lucide-react';
import { REGISTER_SEARCH_IN } from './register';
import type { ContactCriteria, ContactRegisterPage } from './register';

const searchLabel: Readonly<Record<(typeof REGISTER_SEARCH_IN)[number], string>> = { all: 'Tout', name: 'Nom', phone: 'Téléphone', email: 'E-mail' };

export interface ContactFiltersProps {
  criteria: ContactCriteria;
  facets: ContactRegisterPage['facets'] | undefined;
  onChange: (patch: Partial<ContactCriteria>) => void;
}

const asOptions = (choices: readonly { id: string; label: string }[]) => choices.map((choice) => ({ value: choice.id, label: choice.label }));

export function ContactFilters({ criteria, facets, onChange }: ContactFiltersProps) {
  const categories = asOptions(facets?.categories ?? []);
  const properties = asOptions(facets?.properties ?? []);
  const professions = (facets?.professions ?? []).map((profession) => ({ value: profession, label: profession }));
  const extra = [criteria.status !== 'active', criteria.scope !== 'directory'].filter(Boolean).length;
  const none = <p className="text-caption text-fg-subtle">Aucun choix à proposer.</p>;
  return (
    <>
      <ListSearch
        label="Rechercher un contact"
        placeholder="Nom, société, téléphone…"
        value={criteria.search}
        onChange={(search) => { onChange({ search }); }}
        fields={REGISTER_SEARCH_IN.map((value) => ({ value, label: searchLabel[value] }))}
        field={criteria.searchIn}
        onFieldChange={(field) => { onChange({ searchIn: REGISTER_SEARCH_IN.find((value) => value === field) ?? 'all' }); }}
      />
      <FilterButton label="Catégorie" icon={Tag} value={categories.find((option) => option.value === criteria.category)?.label} onClear={() => { onChange({ category: null }); }}>
        {categories.length > 0 ? <FilterOptions single label="Catégorie" options={categories} selected={criteria.category ? [criteria.category] : []} onChange={([category]) => { onChange({ category: category ?? null }); }} /> : none}
      </FilterButton>
      <FilterButton label="Bien ou adresse" icon={Building2} value={properties.find((option) => option.value === criteria.property)?.label} onClear={() => { onChange({ property: null }); }}>
        {properties.length > 0 ? <FilterOptions single label="Bien" options={properties} selected={criteria.property ? [criteria.property] : []} onChange={([property]) => { onChange({ property: property ?? null }); }} /> : none}
      </FilterButton>
      <FilterButton label="Métier" icon={Briefcase} value={criteria.profession ?? undefined} onClear={() => { onChange({ profession: null }); }}>
        {professions.length > 0 ? <FilterOptions single label="Métier" options={professions} selected={criteria.profession ? [criteria.profession] : []} onChange={([profession]) => { onChange({ profession: profession ?? null }); }} /> : none}
      </FilterButton>
      <FilterButton label="Plus de filtres" icon={SlidersHorizontal} count={extra} onClear={() => { onChange({ status: 'active', scope: 'directory' }); }}>
        <div className="flex flex-col gap-3">
          <FilterOptions
            single
            label="Statut"
            options={[{ value: 'active', label: 'Actifs' }, { value: 'archived', label: 'Archivés' }]}
            selected={[criteria.status]}
            onChange={(selected) => { onChange({ status: selected[0] === 'archived' ? 'archived' : 'active' }); }}
          />
          <FilterOptions
            single
            label="Périmètre"
            options={[{ value: 'directory', label: 'Annuaire' }, { value: 'all', label: 'Tous les tiers' }]}
            selected={[criteria.scope]}
            onChange={(selected) => { onChange({ scope: selected[0] === 'all' ? 'all' : 'directory' }); }}
          />
        </div>
      </FilterButton>
    </>
  );
}

export function ContactTokens({ criteria, facets, onChange, onClearAll }: ContactFiltersProps & { onClearAll: () => void }) {
  const tokens: FilterToken[] = [];
  const add = (id: string, label: string, value: string, patch: Partial<ContactCriteria>) => {
    tokens.push({ id, label, value, onRemove: () => { onChange(patch); } });
  };
  if (criteria.category) add('category', 'Catégorie', facets?.categories.find((entry) => entry.id === criteria.category)?.label ?? 'Catégorie', { category: null });
  if (criteria.property) add('property', 'Bien', facets?.properties.find((entry) => entry.id === criteria.property)?.label ?? 'Bien', { property: null });
  if (criteria.profession) add('profession', 'Métier', criteria.profession, { profession: null });
  if (criteria.status === 'archived') add('status', 'Statut', 'Archivés', { status: 'active' });
  if (criteria.scope === 'all') add('scope', 'Périmètre', 'Tous les tiers', { scope: 'directory' });
  return <FilterTokens tokens={tokens} onClearAll={onClearAll} />;
}
