import { z } from 'zod';
import { addDays } from '../../locataires/kit/dates';
import { PERIOD_PRESETS, presetRange } from '../filters';
import { ACTIVITY_GROUPS, ACTIVITY_TYPES, SEARCH_FIELDS } from '../model';
import type { ActivityFilters } from '../model';

export const PERIOD_OPTIONS = [...PERIOD_PRESETS.map(({ value, label }) => ({ value, label })), { value: 'all', label: 'Toute la période' }];
export const CUSTOM_PERIOD = 'custom';

export const COLUMNS = [
  { value: 'date', label: 'Date', locked: true },
  { value: 'actor', label: 'Par' },
  { value: 'action', label: 'Action', locked: true },
  { value: 'object', label: 'Objet' },
  { value: 'detail', label: 'Détail' },
];

const criteriaSchema = z.object({
  group: z.enum(ACTIVITY_GROUPS).nullable().catch(null),
  q: z.string().max(100).catch(''),
  field: z.enum(SEARCH_FIELDS).catch('all'),
  period: z.enum(['7', '30', '90', 'all', CUSTOM_PERIOD]).catch('7'),
  from: z.string().catch(''),
  to: z.string().catch(''),
  actor: z.string().nullable().catch(null),
  type: z.enum(ACTIVITY_TYPES).nullable().catch(null),
  objectType: z.string().nullable().catch(null),
  oldestFirst: z.boolean().catch(false),
});

export type Criteria = z.infer<typeof criteriaSchema>;

export const DEFAULT_CRITERIA: Criteria = { group: null, q: '', field: 'all', period: '7', from: '', to: '', actor: null, type: null, objectType: null, oldestFirst: false };

export const fromSavedFilters = (filters: unknown): Criteria => criteriaSchema.parse(filters);

function periodRange(criteria: Criteria, today: string): { from: string | null; to: string | null } {
  if (criteria.period === 'all') return { from: null, to: null };
  if (criteria.period === CUSTOM_PERIOD) return { from: criteria.from || null, to: criteria.to ? addDays(criteria.to, 1) : null };
  const range = presetRange(Number(criteria.period), today);
  return { from: range.from, to: addDays(range.to, 1) };
}

export function toFilters(criteria: Criteria, search: string, today: string): ActivityFilters {
  return {
    ...periodRange(criteria, today),
    actorId: criteria.actor,
    type: criteria.type,
    subjectType: null,
    subjectId: null,
    group: criteria.group,
    search,
    searchField: criteria.field,
    objectType: criteria.objectType,
  };
}
