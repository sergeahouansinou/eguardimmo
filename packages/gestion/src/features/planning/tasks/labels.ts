import type { BadgeTone } from '@eguardimmo/ui';
import { TASK_PRIORITIES, TASK_STATUSES } from '../model';
import type { TaskPriority, TaskStatus } from '../model';

export const taskStatusBadge: Record<TaskStatus, { label: string; tone: BadgeTone }> = {
  open: { label: 'À faire', tone: 'info' },
  done: { label: 'Terminé', tone: 'success' },
  cancelled: { label: 'Annulé', tone: 'neutral' },
};

export const taskPriorityBadge: Record<TaskPriority, { label: string; tone: BadgeTone }> = {
  urgent: { label: 'Urgente', tone: 'danger' },
  normal: { label: 'Normale', tone: 'neutral' },
  low: { label: 'Basse', tone: 'neutral' },
};

export const TASK_PRIORITY_OPTIONS = TASK_PRIORITIES.map((value) => ({ value, label: taskPriorityBadge[value].label }));

export const STATUS_FILTERS = [
  { value: 'open', label: 'Ouvertes' },
  { value: 'all', label: 'Ouvertes et terminées' },
  { value: 'done', label: 'Terminées' },
  { value: 'cancelled', label: 'Annulées' },
] as const;

export type StatusFilter = (typeof STATUS_FILTERS)[number]['value'];

export const statusOfFilter = (filter: StatusFilter): TaskStatus | null => TASK_STATUSES.find((status) => status === filter) ?? null;

export const INACTIVE_ASSIGNEE = 'Ancien membre (inactif)';
export const UNKNOWN_ASSIGNEE = 'Autre membre';

export const TASK_TABS = [
  { value: 'mine', label: 'Mes tâches' },
  { value: 'team', label: 'Toute l’équipe' },
  { value: 'late', label: 'En retard' },
  { value: 'done', label: 'Terminées' },
] as const;

export type TaskTab = (typeof TASK_TABS)[number]['value'];

export interface TaskTabFilters {
  status: StatusFilter;
  assignee: string;
  overdue: boolean;
}

export function activeTaskTab({ status, assignee, overdue }: TaskTabFilters): TaskTab | '' {
  if (status === 'open' && overdue) return 'late';
  if (status === 'done' && !overdue) return 'done';
  if (status === 'open' && !overdue) return assignee === 'me' ? 'mine' : 'team';
  return '';
}
