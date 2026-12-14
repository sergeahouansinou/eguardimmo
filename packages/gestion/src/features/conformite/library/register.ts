import { z } from 'zod';
import { registerMetaSchema } from '../../register/model';
import type { SortDirection } from '../../register/model';
import { LIBRARY_KINDS, LIBRARY_SUBJECT_TYPES, SCAN_STATUSES } from './model';
import type { LibraryKind } from './model';

export const REGISTER_VIEWS = ['active', 'archived'] as const;
export const REGISTER_SEARCH_IN = ['all', 'name', 'subject'] as const;
export const REGISTER_SHARINGS = ['internal', 'tenant', 'mandant'] as const;
export const REGISTER_SORTS = ['filed_on', 'name', 'size'] as const;
export type LibrarySort = (typeof REGISTER_SORTS)[number];

const id = z.guid();
const count = z.number().int().nonnegative();
const isoDate = z.iso.date();

export const libraryRowSchema = z.object({
  id,
  kind: z.enum(LIBRARY_KINDS),
  description: z.string().nullable(),
  archived_at: z.iso.datetime({ offset: true }).nullable(),
  lock_version: z.number().int().positive(),
  created_at: z.iso.datetime({ offset: true }),
  file: z.object({ id, name: z.string(), mime_type: z.string(), size_bytes: count, scan_status: z.enum(SCAN_STATUSES) }),
  subject: z.object({ type: z.enum(LIBRARY_SUBJECT_TYPES), id, label: z.string().nullable() }).nullable(),
  sharing: z.object({ mandant: z.boolean(), tenant: z.boolean() }).nullable(),
});
export type LibraryRegisterRow = z.infer<typeof libraryRowSchema>;

export const libraryRegisterSchema = z.object({
  data: z.array(libraryRowSchema),
  meta: registerMetaSchema,
  counts: z.object({ active: count, archived: count }),
  facets: z.object({ subjects: z.array(z.object({ type: z.enum(LIBRARY_SUBJECT_TYPES), id, label: z.string() })) }),
});
export type LibraryRegisterPage = z.infer<typeof libraryRegisterSchema>;

export interface LibraryCriteria {
  view: (typeof REGISTER_VIEWS)[number];
  kind: LibraryKind | null;
  subject: string | null;
  filedFrom: string;
  filedTo: string;
  sharing: (typeof REGISTER_SHARINGS)[number] | null;
  search: string;
  searchIn: (typeof REGISTER_SEARCH_IN)[number];
  sort: LibrarySort;
  direction: SortDirection;
}

export const DEFAULT_LIBRARY_CRITERIA: LibraryCriteria = {
  view: 'active',
  kind: null,
  subject: null,
  filedFrom: '',
  filedTo: '',
  sharing: null,
  search: '',
  searchIn: 'all',
  sort: 'filed_on',
  direction: 'desc',
};

export const subjectKey = (subject: { type: string; id: string }): string => `${subject.type}:${subject.id}`;

const savedDate = z.union([isoDate, z.literal('')]).catch('');

const savedCriteriaSchema = z.object({
  view: z.enum(REGISTER_VIEWS).catch('active'),
  kind: z.enum(LIBRARY_KINDS).nullable().catch(null),
  subject: z.string().nullable().catch(null),
  filedFrom: savedDate,
  filedTo: savedDate,
  sharing: z.enum(REGISTER_SHARINGS).nullable().catch(null),
  search: z.string().catch(''),
  searchIn: z.enum(REGISTER_SEARCH_IN).catch('all'),
  sort: z.enum(REGISTER_SORTS).catch('filed_on'),
  direction: z.enum(['asc', 'desc']).catch('desc'),
});

export const libraryCriteriaFromSaved = (saved: Readonly<Record<string, unknown>>): LibraryCriteria => savedCriteriaSchema.parse(saved);

export function libraryRegisterQuery(criteria: LibraryCriteria, canReadSharing: boolean) {
  const q = criteria.search.trim();
  const [subjectType, subjectId] = criteria.subject?.split(':') ?? [];
  return {
    view: criteria.view,
    kind: criteria.kind ?? undefined,
    subject_type: subjectId === undefined ? undefined : subjectType,
    subject_id: subjectId,
    filed_from: criteria.filedFrom === '' ? undefined : criteria.filedFrom,
    filed_to: criteria.filedTo === '' ? undefined : criteria.filedTo,
    sharing: canReadSharing ? (criteria.sharing ?? undefined) : undefined,
    q: q === '' ? undefined : q,
    search_in: q === '' || criteria.searchIn === 'all' ? undefined : criteria.searchIn,
    sort: criteria.sort,
    direction: criteria.direction,
  };
}

export const hasLibraryFilters = (criteria: LibraryCriteria): boolean =>
  criteria.kind !== null || criteria.subject !== null || criteria.filedFrom !== '' || criteria.filedTo !== '' || criteria.sharing !== null || criteria.search.trim() !== '';
