import { fold } from '../../locataires/kit/useListView';
import { libraryKindLabel, librarySubjectLabel } from './labels';
import { LIBRARY_SUBJECT_TYPES } from './model';
import type { LibraryEntry } from './model';

export const ALL = 'tous';
export const NO_SUBJECT = 'aucun';

export interface LibraryFilterState {
  search: string;
  subject: string;
}

export const NO_FILTER: LibraryFilterState = { search: '', subject: ALL };

export const isFiltered = (filters: LibraryFilterState): boolean => filters.search.trim() !== '' || filters.subject !== ALL;

export const subjectFilterOptions = [
  { value: ALL, label: 'Tous les objets' },
  ...LIBRARY_SUBJECT_TYPES.map((type) => ({ value: type, label: librarySubjectLabel[type] })),
  { value: NO_SUBJECT, label: 'Aucun objet' },
];

export function matchesFilters(entry: LibraryEntry, subjectLabel: string, filters: LibraryFilterState): boolean {
  if (filters.subject !== ALL) {
    const type = entry.file.subject?.type ?? NO_SUBJECT;
    if (type !== filters.subject) return false;
  }
  const needle = fold(filters.search.trim());
  if (needle === '') return true;
  return fold(`${entry.file.name} ${subjectLabel} ${libraryKindLabel[entry.kind]}`).includes(needle);
}
