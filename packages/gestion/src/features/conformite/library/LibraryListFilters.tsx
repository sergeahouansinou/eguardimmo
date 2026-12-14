'use client';

import { DateRangeField, FilterButton, FilterOptions, FilterTokens, ListSearch } from '@eguardimmo/ui';
import type { FilterToken } from '@eguardimmo/ui';
import { CalendarDays, FolderOpen, Link2, Share2 } from 'lucide-react';
import { formatDateFr } from '../../locataires/kit/dates';
import { libraryKindLabel, librarySubjectLabel } from './labels';
import { LIBRARY_KINDS } from './model';
import { REGISTER_SEARCH_IN, REGISTER_SHARINGS, subjectKey } from './register';
import type { LibraryCriteria, LibraryRegisterPage } from './register';

const searchLabel: Readonly<Record<(typeof REGISTER_SEARCH_IN)[number], string>> = { all: 'Tout', name: 'Nom du fichier', subject: 'Rattachement' };
export const sharingLabel: Readonly<Record<(typeof REGISTER_SHARINGS)[number], string>> = { internal: 'Interne', tenant: 'Locataire', mandant: 'Mandant' };

export interface LibraryListFiltersProps {
  criteria: LibraryCriteria;
  facets: LibraryRegisterPage['facets'] | undefined;
  canReadSharing: boolean;
  onChange: (patch: Partial<LibraryCriteria>) => void;
}

const subjectOption = (subject: LibraryRegisterPage['facets']['subjects'][number]) => ({ value: subjectKey(subject), label: `${subject.label} (${librarySubjectLabel[subject.type].toLowerCase()})` });

export function LibraryListFilters({ criteria, facets, canReadSharing, onChange }: LibraryListFiltersProps) {
  const subjects = facets?.subjects.map(subjectOption) ?? [];
  return (
    <>
      <ListSearch
        label="Rechercher un document"
        placeholder="Nom du fichier, bien, locataire…"
        value={criteria.search}
        onChange={(search) => { onChange({ search }); }}
        fields={REGISTER_SEARCH_IN.map((value) => ({ value, label: searchLabel[value] }))}
        field={criteria.searchIn}
        onFieldChange={(field) => { onChange({ searchIn: REGISTER_SEARCH_IN.find((value) => value === field) ?? 'all' }); }}
      />
      <FilterButton label="Catégorie" icon={FolderOpen} value={criteria.kind ? libraryKindLabel[criteria.kind] : undefined} onClear={() => { onChange({ kind: null }); }}>
        <FilterOptions
          single
          label="Catégorie"
          options={LIBRARY_KINDS.map((value) => ({ value, label: libraryKindLabel[value] }))}
          selected={criteria.kind ? [criteria.kind] : []}
          onChange={(selected) => { onChange({ kind: LIBRARY_KINDS.find((value) => value === selected[0]) ?? null }); }}
        />
      </FilterButton>
      <FilterButton label="Rattaché à" icon={Link2} value={subjects.find((option) => option.value === criteria.subject)?.label} onClear={() => { onChange({ subject: null }); }}>
        {subjects.length > 0 ? (
          <FilterOptions single label="Objet" options={subjects} selected={criteria.subject ? [criteria.subject] : []} onChange={([subject]) => { onChange({ subject: subject ?? null }); }} />
        ) : (
          <p className="text-caption text-fg-subtle">Aucun rattachement à proposer.</p>
        )}
      </FilterButton>
      <FilterButton label="Date" icon={CalendarDays} count={[criteria.filedFrom, criteria.filedTo].filter(Boolean).length} onClear={() => { onChange({ filedFrom: '', filedTo: '' }); }}>
        <DateRangeField
          legend="Déposé entre"
          from={criteria.filedFrom}
          to={criteria.filedTo}
          onFromChange={(filedFrom) => { onChange({ filedFrom }); }}
          onToChange={(filedTo) => { onChange({ filedTo }); }}
        />
      </FilterButton>
      {canReadSharing ? (
        <FilterButton label="Partage" icon={Share2} value={criteria.sharing ? sharingLabel[criteria.sharing] : undefined} onClear={() => { onChange({ sharing: null }); }}>
          <FilterOptions
            single
            label="Visible par"
            options={REGISTER_SHARINGS.map((value) => ({ value, label: sharingLabel[value] }))}
            selected={criteria.sharing ? [criteria.sharing] : []}
            onChange={(selected) => { onChange({ sharing: REGISTER_SHARINGS.find((value) => value === selected[0]) ?? null }); }}
          />
        </FilterButton>
      ) : null}
    </>
  );
}

export function LibraryTokens({ criteria, facets, onChange, onClearAll }: Omit<LibraryListFiltersProps, 'canReadSharing'> & { onClearAll: () => void }) {
  const tokens: FilterToken[] = [];
  const add = (id: string, label: string, value: string, patch: Partial<LibraryCriteria>) => {
    tokens.push({ id, label, value, onRemove: () => { onChange(patch); } });
  };
  if (criteria.kind) add('kind', 'Catégorie', libraryKindLabel[criteria.kind], { kind: null });
  if (criteria.subject) add('subject', 'Rattaché à', facets?.subjects.find((entry) => subjectKey(entry) === criteria.subject)?.label ?? 'Objet', { subject: null });
  if (criteria.filedFrom) add('filedFrom', 'Déposé depuis', formatDateFr(criteria.filedFrom), { filedFrom: '' });
  if (criteria.filedTo) add('filedTo', 'Déposé jusqu’au', formatDateFr(criteria.filedTo), { filedTo: '' });
  if (criteria.sharing) add('sharing', 'Partage', sharingLabel[criteria.sharing], { sharing: null });
  return <FilterTokens tokens={tokens} onClearAll={onClearAll} />;
}
