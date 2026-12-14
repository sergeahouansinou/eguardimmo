import { z } from 'zod';
import { registerMetaSchema } from '../../register/model';
import type { SortDirection } from '../../register/model';
import { id, isoDate, oneOf, timestamp } from '../shared/schemas';

export const REGISTER_STATES = ['conforming', 'expiring', 'missing'] as const;
export type RegisterState = (typeof REGISTER_STATES)[number];
export const REGISTER_VIEWS = ['to_process', 'all'] as const;
export const REGISTER_SEARCH_IN = ['all', 'tenant', 'property', 'insurer'] as const;
export const REGISTER_SORTS = ['tenant', 'unit', 'ends_on'] as const;
export type RegisterSort = (typeof REGISTER_SORTS)[number];

const count = z.number().int().nonnegative();
const addressPart = z.string().nullish();

export const registerRowSchema = z.object({
  lease: z.object({ id, reference: z.string() }),
  tenants: z.array(z.object({ id, display_name: z.string() })),
  unit: z.object({
    id,
    reference: z.string(),
    property: z.object({ id, name: z.string() }),
    address: z.object({ line1: addressPart, line2: addressPart, postal_code: addressPart, city: addressPart, country: addressPart }).nullable(),
  }),
  insurer: z.string().nullable(),
  ends_on: isoDate.nullable(),
  state: z.enum(REGISTER_STATES),
  rejected: z.boolean(),
  pending_submission_id: id.nullable(),
  last_reminded_at: timestamp.nullable(),
  remind_available_on: isoDate.nullable(),
});
export type RegisterRow = z.infer<typeof registerRowSchema>;

export const registerPageSchema = z.object({
  data: z.array(registerRowSchema),
  meta: registerMetaSchema,
  counts: z.object({ to_process: count, all: count }),
  kpis: z.object({
    total: count,
    conforming: count,
    missing: z.object({ count, names: z.array(z.string()), lease_ids: z.array(id) }),
    expiring: z.object({ count, names: z.array(z.string()), days: count }),
    reminders_this_month: count,
    pending_submissions: count,
  }),
  facets: z.object({ properties: z.array(z.object({ id, label: z.string() })) }),
});
export type RegisterPage = z.infer<typeof registerPageSchema>;

export const bulkReminderSchema = oneOf(z.object({ sent: z.array(id), skipped: z.array(z.object({ lease_id: id, code: z.string() })) }));
export type BulkReminderOutcome = z.infer<typeof bulkReminderSchema>['data'];

export const MAX_REMINDERS = 100;

export interface RegisterCriteria {
  view: (typeof REGISTER_VIEWS)[number];
  state: RegisterState | null;
  property: string | null;
  endsFrom: string;
  endsTo: string;
  search: string;
  searchIn: (typeof REGISTER_SEARCH_IN)[number];
  sort: RegisterSort;
  direction: SortDirection;
}

export const DEFAULT_REGISTER_CRITERIA: RegisterCriteria = {
  view: 'to_process',
  state: null,
  property: null,
  endsFrom: '',
  endsTo: '',
  search: '',
  searchIn: 'all',
  sort: 'tenant',
  direction: 'asc',
};

const savedDate = z.union([isoDate, z.literal('')]).catch('');

const savedCriteriaSchema = z.object({
  view: z.enum(REGISTER_VIEWS).catch(DEFAULT_REGISTER_CRITERIA.view),
  state: z.enum(REGISTER_STATES).nullable().catch(null),
  property: z.string().nullable().catch(null),
  endsFrom: savedDate,
  endsTo: savedDate,
  search: z.string().catch(''),
  searchIn: z.enum(REGISTER_SEARCH_IN).catch('all'),
  sort: z.enum(REGISTER_SORTS).catch('tenant'),
  direction: z.enum(['asc', 'desc']).catch('asc'),
});

export const registerCriteriaFromSaved = (saved: Readonly<Record<string, unknown>>): RegisterCriteria => savedCriteriaSchema.parse(saved);

export function registerQuery(criteria: RegisterCriteria) {
  const q = criteria.search.trim();
  return {
    view: criteria.view,
    state: criteria.state ?? undefined,
    property: criteria.property ?? undefined,
    ends_from: criteria.endsFrom === '' ? undefined : criteria.endsFrom,
    ends_to: criteria.endsTo === '' ? undefined : criteria.endsTo,
    q: q === '' ? undefined : q,
    search_in: q === '' || criteria.searchIn === 'all' ? undefined : criteria.searchIn,
    sort: criteria.sort,
    direction: criteria.direction,
  };
}

export const hasRegisterFilters = (criteria: RegisterCriteria): boolean =>
  criteria.state !== null || criteria.property !== null || criteria.endsFrom !== '' || criteria.endsTo !== '' || criteria.search.trim() !== '';
