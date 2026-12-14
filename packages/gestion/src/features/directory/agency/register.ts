import { z } from 'zod';
import { registerMetaSchema } from '../../register/model';
import type { SortDirection } from '../../register/model';
import { CONTACT_KINDS } from '../model';

export const REGISTER_VIEWS = ['all', 'craftsman', 'syndic', 'guarantor', 'other'] as const;
export const REGISTER_STATUSES = ['active', 'archived'] as const;
export const REGISTER_SCOPES = ['directory', 'all'] as const;
export const REGISTER_SEARCH_IN = ['all', 'name', 'phone', 'email'] as const;
export const REGISTER_SORTS = ['name', 'profession'] as const;
export type ContactSort = (typeof REGISTER_SORTS)[number];

const id = z.guid();
const count = z.number().int().nonnegative();
const choice = z.object({ id, label: z.string() });

export const contactRowSchema = z.object({
  id,
  display_name: z.string(),
  kind: z.enum(CONTACT_KINDS),
  profession: z.string().nullable(),
  is_archived: z.boolean(),
  categories: z.array(z.object({ id, key: z.string(), label: z.string(), semantic_key: z.string().nullable() })),
  is_guarantor: z.boolean(),
  phone: z.string().nullable(),
  email: z.string().nullable(),
  properties: z.object({ count, label: z.string().nullable() }),
});
export type ContactRow = z.infer<typeof contactRowSchema>;

export const contactRegisterSchema = z.object({
  data: z.array(contactRowSchema),
  meta: registerMetaSchema,
  counts: z.object({ all: count, craftsman: count, syndic: count, guarantor: count, other: count }),
  facets: z.object({ categories: z.array(choice), properties: z.array(choice), professions: z.array(z.string()) }),
});
export type ContactRegisterPage = z.infer<typeof contactRegisterSchema>;

export interface ContactCriteria {
  view: (typeof REGISTER_VIEWS)[number];
  status: (typeof REGISTER_STATUSES)[number];
  scope: (typeof REGISTER_SCOPES)[number];
  category: string | null;
  property: string | null;
  profession: string | null;
  search: string;
  searchIn: (typeof REGISTER_SEARCH_IN)[number];
  sort: ContactSort;
  direction: SortDirection;
}

export const DEFAULT_CONTACT_CRITERIA: ContactCriteria = {
  view: 'all',
  status: 'active',
  scope: 'directory',
  category: null,
  property: null,
  profession: null,
  search: '',
  searchIn: 'all',
  sort: 'name',
  direction: 'asc',
};

const savedCriteriaSchema = z.object({
  view: z.enum(REGISTER_VIEWS).catch('all'),
  status: z.enum(REGISTER_STATUSES).catch('active'),
  scope: z.enum(REGISTER_SCOPES).catch('directory'),
  category: z.guid().nullable().catch(null),
  property: z.guid().nullable().catch(null),
  profession: z.string().nullable().catch(null),
  search: z.string().catch(''),
  searchIn: z.enum(REGISTER_SEARCH_IN).catch('all'),
  sort: z.enum(REGISTER_SORTS).catch('name'),
  direction: z.enum(['asc', 'desc']).catch('asc'),
});

export const contactCriteriaFromSaved = (saved: Readonly<Record<string, unknown>>): ContactCriteria => savedCriteriaSchema.parse(saved);

export function contactRegisterQuery(criteria: ContactCriteria) {
  const q = criteria.search.trim();
  return {
    view: criteria.view,
    status: criteria.status,
    scope: criteria.scope,
    category: criteria.category ?? undefined,
    property: criteria.property ?? undefined,
    profession: criteria.profession ?? undefined,
    q: q === '' ? undefined : q,
    search_in: q === '' || criteria.searchIn === 'all' ? undefined : criteria.searchIn,
    sort: criteria.sort,
    direction: criteria.direction,
  };
}

export const hasContactFilters = (criteria: ContactCriteria): boolean =>
  criteria.category !== null || criteria.property !== null || criteria.profession !== null || criteria.search.trim() !== '' || criteria.status !== 'active' || criteria.scope !== 'directory';

export function categoryText(row: Pick<ContactRow, 'categories' | 'is_guarantor'>): string {
  const labels = row.categories.map((category) => category.label);
  if (row.is_guarantor) labels.push('Garant');
  return [...new Set(labels)].join(', ') || '—';
}

export function propertiesText(row: Pick<ContactRow, 'properties'>): string {
  const { count: total, label } = row.properties;
  if (total === 0) return '—';
  if (total === 1 && label !== null) return label;
  return `${String(total)} bien${total > 1 ? 's' : ''}`;
}

export const CONTACT_CSV_HEADERS = ['Contact', 'Métier', 'Catégorie', 'Téléphone', 'E-mail', 'Biens suivis'];

export const contactCsvRow = (row: ContactRow): string[] => [row.display_name, row.profession ?? '', categoryText(row), row.phone ?? '', row.email ?? '', propertiesText(row)];
