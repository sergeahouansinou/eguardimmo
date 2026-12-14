export const EVENT_KINDS = ['visit', 'appointment', 'deadline', 'reminder'] as const;
export type EventKind = (typeof EVENT_KINDS)[number];

export const RECURRENCES = ['none', 'weekly', 'monthly', 'yearly'] as const;
export type Recurrence = (typeof RECURRENCES)[number];

export const REMINDER_OFFSETS = [60, 1440] as const;
export type ReminderOffset = (typeof REMINDER_OFFSETS)[number];

export const TASK_STATUSES = ['open', 'done', 'cancelled'] as const;
export type TaskStatus = (typeof TASK_STATUSES)[number];

export const TASK_PRIORITIES = ['urgent', 'normal', 'low'] as const;
export type TaskPriority = (typeof TASK_PRIORITIES)[number];

export const TASK_LIST_TABS = ['mine', 'team', 'overdue', 'done'] as const;
export type TaskListTab = (typeof TASK_LIST_TABS)[number];

export const TASK_SEARCH_FIELDS = ['all', 'title', 'property', 'tenant'] as const;
export type TaskSearchField = (typeof TASK_SEARCH_FIELDS)[number];

export const EVENT_SEARCH_FIELDS = ['all', 'title', 'property', 'person'] as const;
export type EventSearchField = (typeof EVENT_SEARCH_FIELDS)[number];

export interface NamedRef {
  id: string;
  name: string;
}

export interface UnitRef {
  id: string;
  reference: string;
}

export const MAX_ATTENDEES = 20;
export const MAX_BULK_TASKS = 100;
export const MAX_RANGE_DAYS = 62;

export interface Occurrence {
  eventId: string;
  occurrenceOn: string;
  kind: EventKind;
  title: string;
  startTime: string | null;
  timezone: string | null;
  allDay: boolean;
  startsAt: string | null;
  recurrence: Recurrence;
  propertyId: string | null;
  unitId: string | null;
  leaseId: string | null;
  property?: NamedRef | null;
  unit?: UnitRef | null;
  attendeeNames?: (string | null)[];
  tenants?: NamedRef[];
}

export interface OccurrenceFilters {
  kind?: EventKind | null;
  collaborator?: string | null;
  propertyId?: string | null;
  unitId?: string | null;
  q?: string | null;
  searchIn?: EventSearchField | null;
}

export interface EventAttendee {
  userId: string | null;
  partyId: string | null;
}

export interface PlanningEvent {
  id: string;
  kind: EventKind;
  title: string;
  notes: string | null;
  startsOn: string;
  startTime: string | null;
  timezone: string | null;
  allDay: boolean;
  recurrence: Recurrence;
  recurrenceUntil: string | null;
  reminderOffsetMinutes: ReminderOffset | null;
  propertyId: string | null;
  unitId: string | null;
  leaseId: string | null;
  attendees: EventAttendee[];
  createdByUserId: string;
  cancelledAt: string | null;
  lockVersion: number;
}

export interface EventInput {
  kind: EventKind;
  title: string;
  notes: string;
  startsOn: string;
  startTime: string;
  recurrence: Recurrence;
  recurrenceUntil: string;
  reminderOffsetMinutes: ReminderOffset | null;
  propertyId: string;
  unitId: string;
  leaseId: string;
  attendees: EventAttendee[];
}

export interface PlanningTask {
  id: string;
  title: string;
  dueOn: string;
  status: TaskStatus;
  isOverdue: boolean;
  assigneeUserId: string | null;
  assigneeActive: boolean | null;
  doneAt: string | null;
  doneByUserId: string | null;
  remindDaysBefore: number | null;
  propertyId: string | null;
  unitId: string | null;
  leaseId: string | null;
  createdByUserId: string;
  lockVersion: number;
  priority?: TaskPriority;
  assigneeName?: string | null;
  property?: NamedRef | null;
  unit?: UnitRef | null;
  tenants?: NamedRef[];
}

export interface TaskInput {
  title: string;
  dueOn: string;
  assigneeUserId: string;
  remindDaysBefore: number | null;
  propertyId: string;
  unitId: string;
  leaseId: string;
  priority?: TaskPriority;
}

export interface TaskQuery {
  cursor?: string | null;
  perPage?: number;
  status?: TaskStatus | null;
  assignee?: string | null;
  propertyId?: string | null;
  unitId?: string | null;
  dueFrom?: string | null;
  dueTo?: string | null;
  overdue?: boolean;
  tab?: TaskListTab | null;
  priority?: TaskPriority | null;
  q?: string | null;
  searchIn?: TaskSearchField | null;
  page?: number | null;
}

export interface TaskPageTotals {
  total: number;
  page: number;
  lastPage: number;
  perPage: number;
}

export type TaskTabCounts = Record<TaskListTab | 'open', number>;

export interface TaskPage {
  items: PlanningTask[];
  nextCursor: string | null;
  totals?: TaskPageTotals;
  tabs?: TaskTabCounts;
}
