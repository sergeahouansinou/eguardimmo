'use client';

import { Select } from '@eguardimmo/ui';
import { SearchInput } from '../../locataires/kit';
import { ALL, subjectFilterOptions } from './filterState';
import type { LibraryFilterState } from './filterState';
import { libraryKindLabel } from './labels';
import { LIBRARY_KINDS } from './model';
import type { LibraryKind } from './model';

const kindOptions = [{ value: ALL, label: 'Toutes les catégories' }, ...LIBRARY_KINDS.map((kind) => ({ value: kind, label: libraryKindLabel[kind] }))];
const isKind = (value: string): value is LibraryKind => LIBRARY_KINDS.some((kind) => kind === value);

export interface LibraryFiltersProps {
  kind: LibraryKind | null;
  filters: LibraryFilterState;
  onKind: (kind: LibraryKind | null) => void;
  onFilters: (filters: LibraryFilterState) => void;
}

export function LibraryFilters({ kind, filters, onKind, onFilters }: LibraryFiltersProps) {
  return (
    <div className="flex flex-wrap items-end gap-3">
      <SearchInput label="Rechercher un document" placeholder="Nom du fichier, bien, locataire…" value={filters.search} onValueChange={(search) => { onFilters({ ...filters, search }); }} />
      <div className="w-full sm:w-52">
        <Select label="Catégorie" placeholder="Toutes les catégories" options={kindOptions} value={kind ?? ALL} onValueChange={(value) => { onKind(isKind(value) ? value : null); }} />
      </div>
      <div className="w-full sm:w-52">
        <Select label="Rattaché à" placeholder="Tous les objets" options={subjectFilterOptions} value={filters.subject} onValueChange={(subject) => { onFilters({ ...filters, subject }); }} />
      </div>
    </div>
  );
}
