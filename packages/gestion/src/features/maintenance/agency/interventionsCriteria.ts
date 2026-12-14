import { z } from 'zod';
import { addDays } from '../../locataires/kit/dates';
import { INTERVENTION_SEARCH_FIELDS, INTERVENTION_STATUSES, INTERVENTION_TABS, ORIGINS, PRIORITIES } from '../model';
import type { InterventionQuery } from '../model';

const text = z.string().catch('');
const day = z.string().regex(/^(\d{4}-\d{2}-\d{2})?$/).catch('');

const criteriaSchema = z.object({
  tab: z.enum(INTERVENTION_TABS).catch('open'),
  q: z.string().max(80).catch(''),
  searchIn: z.enum(INTERVENTION_SEARCH_FIELDS).catch('all'),
  propertyId: text,
  priority: z.enum(['', ...PRIORITIES]).catch(''),
  dueFrom: day,
  dueTo: day,
  supplierId: text,
  status: z.enum(['', ...INTERVENTION_STATUSES]).catch(''),
  origin: z.enum(['', ...ORIGINS]).catch(''),
  overdue: z.boolean().catch(false),
  sort: z.enum(['priority', 'due']).catch('priority'),
});

export type InterventionCriteria = z.infer<typeof criteriaSchema>;

export const DEFAULT_INTERVENTION_CRITERIA: InterventionCriteria = criteriaSchema.parse({});

export const readInterventionCriteria = (saved: Record<string, unknown>): InterventionCriteria => criteriaSchema.parse(saved);

export const isDueRangeInvalid = ({ dueFrom, dueTo }: Pick<InterventionCriteria, 'dueFrom' | 'dueTo'>): boolean => dueFrom !== '' && dueTo !== '' && dueTo < dueFrom;

export function toInterventionQuery(criteria: InterventionCriteria, page: number, perPage: number): InterventionQuery {
  const invalid = isDueRangeInvalid(criteria);
  const search = criteria.q.trim();
  return {
    tab: criteria.tab,
    search: search === '' ? undefined : search,
    searchIn: criteria.searchIn,
    propertyId: criteria.propertyId || undefined,
    priority: criteria.priority || undefined,
    dueFrom: criteria.dueFrom === '' || invalid ? undefined : criteria.dueFrom,
    dueTo: criteria.dueTo === '' || invalid ? undefined : addDays(criteria.dueTo, 1),
    supplierPartyId: criteria.supplierId || undefined,
    status: criteria.status || undefined,
    origin: criteria.origin || undefined,
    overdue: criteria.overdue ? true : undefined,
    sort: criteria.sort,
    page,
    perPage,
  };
}
