import { z } from 'zod';
import { TASK_LIST_TABS, TASK_SEARCH_FIELDS } from '../model';
import type { TaskQuery } from '../model';

const text = z.string().catch('');
const day = z.string().regex(/^(\d{4}-\d{2}-\d{2})?$/).catch('');

const criteriaSchema = z.object({
  tab: z.enum(TASK_LIST_TABS).catch('team'),
  q: z.string().max(100).catch(''),
  searchIn: z.enum(TASK_SEARCH_FIELDS).catch('all'),
  assignee: text,
  priority: z.enum(['', 'urgent', 'normal', 'low']).catch(''),
  propertyId: text,
  status: z.enum(['', 'open', 'done', 'cancelled']).catch(''),
  overdue: z.boolean().catch(false),
  dueFrom: day,
  dueTo: day,
});

export type TaskCriteria = z.infer<typeof criteriaSchema>;

export const DEFAULT_TASK_CRITERIA: TaskCriteria = criteriaSchema.parse({});

export const readTaskCriteria = (saved: Record<string, unknown>): TaskCriteria => criteriaSchema.parse(saved);

export const isRangeInvalid = ({ dueFrom, dueTo }: Pick<TaskCriteria, 'dueFrom' | 'dueTo'>): boolean => dueFrom !== '' && dueTo !== '' && dueTo <= dueFrom;

export function toTaskQuery(criteria: TaskCriteria, page: number, perPage: number): TaskQuery {
  return {
    tab: criteria.tab,
    q: criteria.q.trim(),
    searchIn: criteria.searchIn,
    assignee: criteria.assignee || null,
    priority: criteria.priority || null,
    propertyId: criteria.propertyId || null,
    status: criteria.status || null,
    overdue: criteria.overdue,
    dueFrom: criteria.dueFrom || null,
    dueTo: criteria.dueTo || null,
    page,
    perPage,
  };
}
