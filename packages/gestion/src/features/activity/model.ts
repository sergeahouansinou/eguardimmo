import type { Currency } from '../../format/money';
import type { Page } from '../orgapi/model';

export const ACTIVITY_TYPES = ['droits', 'paiement', 'document', 'export', 'securite', 'autre'] as const;
export type ActivityType = (typeof ACTIVITY_TYPES)[number];

export const ACTOR_KINDS = ['member', 'tenant', 'owner', 'support', 'system', 'other'] as const;
export type ActorKind = (typeof ACTOR_KINDS)[number];

export const ACTIVITY_GROUPS = ['money', 'rights', 'documents'] as const;
export type ActivityGroup = (typeof ACTIVITY_GROUPS)[number];

export const SEARCH_FIELDS = ['all', 'action', 'object', 'actor'] as const;
export type SearchField = (typeof SEARCH_FIELDS)[number];

export const MAX_RANGE_DAYS = 366;
export const PAGE_SIZE = 25;

export interface ActivityActor {
  kind: ActorKind;
  id: string | null;
  name: string | null;
  active: boolean | null;
}

export interface ActivitySubject {
  type: string;
  id: string;
  label?: string | null | undefined;
}

type Scalar = string | number | boolean | null | undefined;

export interface ActivitySummary {
  method?: Scalar;
  rows?: Scalar;
  from?: Scalar;
  to?: Scalar;
  count?: Scalar;
  kind?: Scalar;
  type?: Scalar;
  role?: { old: string | null; new: string | null } | undefined;
  amount?: { amount: number; currency: Currency } | undefined;
}

export interface ActivityEntry {
  id: string;
  occurredAt: string;
  type: ActivityType;
  label: string;
  actor: ActivityActor;
  subject: ActivitySubject | null;
  action: string | null;
  ip: string | null;
  device: string | null;
  summary?: ActivitySummary;
}

export interface ActivityChange {
  field: string;
  before: string;
  after: string;
}

export interface ActivityMetadataItem {
  key: string;
  value: string;
}

export interface ActivityDetail extends ActivityEntry {
  action: string;
  reference: string | null;
  changes: ActivityChange[];
  metadata: ActivityMetadataItem[];
}

export interface ActivityFilters {
  from: string | null;
  to: string | null;
  actorId: string | null;
  type: ActivityType | null;
  subjectType: string | null;
  subjectId: string | null;
  group?: ActivityGroup | null;
  search?: string | null;
  searchField?: SearchField;
  objectType?: string | null;
}

export interface ActivityQuery extends ActivityFilters {
  cursor: string | null;
  perPage?: number;
  oldestFirst?: boolean;
  withCounts?: boolean;
}

export type ActivityCounts = Record<'all' | ActivityGroup, number>;

export type ActivityPage = Page<ActivityEntry> & { total?: number; counts?: ActivityCounts };

export const EMPTY_FILTERS: ActivityFilters = { from: null, to: null, actorId: null, type: null, subjectType: null, subjectId: null };
