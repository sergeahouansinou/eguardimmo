'use client';

import { ColumnsMenu, FilterBar, FilterButton, FilterOptions, ListSearch } from '@eguardimmo/ui';
import { MapPin, SlidersHorizontal, Tags, UsersRound } from 'lucide-react';
import { useOrgMembers, useOrgPropertyChoices, useOrgUnitChoices } from '../../orgapi';
import { KIND_LABELS } from '../agenda/labels';
import { EVENT_SEARCH_FIELDS } from '../model';
import type { EventKind, EventSearchField } from '../model';
import { AGENCY_SOURCES, AGENCY_SOURCE_LABELS } from './agendaView';
import type { AgendaCriteria } from './agendaView';

const SEARCH_LABELS: Readonly<Record<EventSearchField, string>> = { all: 'Tout', title: 'Titre', property: 'Bien', person: 'Personne' };
const WEEKDAY_COLUMNS = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'].map((label, index) => ({ value: String(index + 1), label }));
const KINDS: readonly EventKind[] = ['visit', 'appointment', 'deadline', 'reminder'];
const KIND_OPTIONS = KINDS.map((value) => ({ value, label: KIND_LABELS[value] }));
const SOURCE_OPTIONS = AGENCY_SOURCES.map((value) => ({ value, label: AGENCY_SOURCE_LABELS[value] }));

export interface AgendaFilterBarProps {
  criteria: AgendaCriteria;
  onChange: (patch: Partial<AgendaCriteria>) => void;
  summary: string;
  weekdays: readonly string[] | null;
  onWeekdaysChange: (visible: string[]) => void;
}

const labelOf = (options: readonly { value: string; label: string }[], value: string): string | undefined => options.find((option) => option.value === value)?.label;

export function AgendaFilterBar({ criteria, onChange, summary, weekdays, onWeekdaysChange }: AgendaFilterBarProps) {
  const members = useOrgMembers();
  const properties = useOrgPropertyChoices();
  const units = useOrgUnitChoices(criteria.propertyId || null);
  const collaborators = [{ value: 'me', label: 'Moi' }, ...(members.data?.choices ?? []).filter((member) => !member.self).map((member) => ({ value: member.userId, label: member.name }))];
  const propertyOptions = (properties.data ?? []).map((property) => ({ value: property.id, label: property.name }));
  const unitOptions = (units.data ?? []).map((unit) => ({ value: unit.id, label: unit.reference }));
  const allSources = criteria.sources.length === AGENCY_SOURCES.length;
  const typeValue = [labelOf(KIND_OPTIONS, criteria.kind), allSources ? undefined : `${String(criteria.sources.length)} sur ${String(AGENCY_SOURCES.length)} éléments`].filter(Boolean).join(', ');

  return (
    <FilterBar summary={summary} end={weekdays === null ? undefined : <ColumnsMenu columns={WEEKDAY_COLUMNS} visible={weekdays} onChange={onWeekdaysChange} />}>
      <ListSearch
        label="Rechercher dans les rendez-vous"
        placeholder="Titre, bien, personne…"
        value={criteria.q}
        onChange={(q) => { onChange({ q }); }}
        fields={EVENT_SEARCH_FIELDS.map((value) => ({ value, label: SEARCH_LABELS[value] }))}
        field={criteria.searchIn}
        onFieldChange={(next) => { onChange({ searchIn: EVENT_SEARCH_FIELDS.find((value) => value === next) ?? 'all' }); }}
      />
      <FilterButton label="Type" icon={Tags} value={typeValue || undefined} onClear={() => { onChange({ kind: '', sources: AGENCY_SOURCES }); }}>
        <FilterOptions label="Éléments affichés" options={SOURCE_OPTIONS} selected={[...criteria.sources]} onChange={(selected) => { onChange({ sources: AGENCY_SOURCES.filter((source) => selected.includes(source)) }); }} />
        <FilterOptions label="Type de rendez-vous" single options={KIND_OPTIONS} selected={criteria.kind ? [criteria.kind] : []} onChange={(selected) => { onChange({ kind: KINDS.find((kind) => kind === selected[0]) ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Collaborateur" icon={UsersRound} value={labelOf(collaborators, criteria.collaborator)} onClear={() => { onChange({ collaborator: '' }); }}>
        <FilterOptions label="Collaborateur" single options={collaborators} selected={criteria.collaborator ? [criteria.collaborator] : []} onChange={(selected) => { onChange({ collaborator: selected[0] ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Bien ou adresse" icon={MapPin} value={labelOf(propertyOptions, criteria.propertyId)} onClear={() => { onChange({ propertyId: '', unitId: '' }); }}>
        <FilterOptions label="Bien" single options={propertyOptions} selected={criteria.propertyId ? [criteria.propertyId] : []} onChange={(selected) => { onChange({ propertyId: selected[0] ?? '', unitId: '' }); }} />
      </FilterButton>
      <FilterButton label="Plus de filtres" icon={SlidersHorizontal} count={criteria.unitId ? 1 : 0} onClear={() => { onChange({ unitId: '' }); }}>
        {criteria.propertyId === '' ? (
          <p className="px-2 py-1.5 text-caption text-fg-subtle">Choisissez d’abord un bien pour filtrer par lot.</p>
        ) : (
          <FilterOptions label="Lot" single options={unitOptions} selected={criteria.unitId ? [criteria.unitId] : []} onChange={(selected) => { onChange({ unitId: selected[0] ?? '' }); }} />
        )}
      </FilterButton>
    </FilterBar>
  );
}
