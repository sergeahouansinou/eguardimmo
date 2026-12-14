import type { ActType, CaseStatus, Money, ReceivableType } from './model';

export const DEBT_TABS = ['current', 'plan', 'procedure', 'settled'] as const;
export type DebtTab = (typeof DEBT_TABS)[number];
export const SEARCH_FIELDS = ['all', 'tenant', 'property', 'mandant'] as const;
export type SearchField = (typeof SEARCH_FIELDS)[number];
export const LAST_REMINDERS = ['never', 'within_7', 'over_7', 'over_30'] as const;
export type LastReminder = (typeof LAST_REMINDERS)[number];
export const NEXT_STEPS = ['first_reminder', 'second_reminder', 'formal_notice', 'transmission', 'follow_up'] as const;
export type NextStep = (typeof NEXT_STEPS)[number];
export const DEBT_SORTS = ['days_overdue', 'due_date', 'outstanding', 'tenant'] as const;
export type DebtSort = (typeof DEBT_SORTS)[number];
export const DEBT_BUCKETS = ['0_30', '31_90', 'over_90'] as const;
export type DebtBucket = (typeof DEBT_BUCKETS)[number];
export const DEBT_SEGMENTS = ['lt_10', '10_19', '20_30', 'over_30'] as const;
export type DebtSegment = (typeof DEBT_SEGMENTS)[number];
export const REMINDER_STATUSES = ['queued', 'already_reminded', 'no_account', 'nothing_due'] as const;
export type ReminderStatus = (typeof REMINDER_STATUSES)[number];
export const TIMELINE_TYPES = ['installment', 'invoice', 'reminder', 'formal_notice', 'call', 'email', 'visit', 'payment_plan', 'bailiff_action', 'note', 'transmission', 'revocation', 'open', 'in_plan', 'closed', 'uncollectible'] as const;
export type TimelineType = (typeof TIMELINE_TYPES)[number];
export type PaymentMeans = 'transfer' | 'cheque' | 'cash' | 'direct_debit' | 'card';

export interface DebtQuery {
  tab: DebtTab;
  q?: string;
  in?: SearchField;
  ageMin?: number;
  ageMax?: number;
  amountMin?: number;
  amountMax?: number;
  property?: string;
  mandant?: string;
  lastReminder?: LastReminder;
  nextStep?: NextStep;
  sort: DebtSort;
  direction: 'asc' | 'desc';
  page: number;
  perPage: number;
}

export interface Address {
  line1: string;
  line2: string | null;
  postalCode: string | null;
  city: string;
  country: string;
}

export interface DebtUnit {
  id: string;
  reference: string;
  address: Address;
  propertyId: string;
  propertyName: string;
}

export interface DebtCase {
  id: string;
  number: string;
  status: CaseStatus;
  closedOn: string | null;
  procedure: boolean;
}

export interface Reminders {
  count: number;
  lastOn: string | null;
}

export interface DebtRow {
  partyId: string;
  partyName: string | null;
  leaseId: string;
  leaseReference: string;
  unit: DebtUnit | null;
  mandant: { partyId: string; name: string | null } | null;
  outstanding: Money;
  items: number;
  oldestDueDate: string | null;
  daysOverdue: number | null;
  hasAccount: boolean;
  reminders: Reminders;
  nextStep: NextStep | null;
  case: DebtCase | null;
}

export interface DebtPart {
  outstanding: Money;
  items: number;
  debts: number;
}

export interface DebtPage {
  rows: DebtRow[];
  asOf: string;
  page: number;
  perPage: number;
  total: number;
  totalOutstanding: Money;
  tabs: Record<DebtTab, number>;
  summary: {
    total: Money;
    debts: number;
    tenants: number;
    mandants: number;
    buckets: (DebtPart & { bucket: DebtBucket })[];
    distribution: (DebtPart & { segment: DebtSegment })[];
    unassigned: { items: number; outstanding: Money };
  };
  choices: { mandants: { partyId: string; name: string | null }[]; properties: { id: string; name: string }[] };
}

export interface ReminderTargetIds {
  leaseId: string;
  partyId: string;
}

export interface ReminderResult extends ReminderTargetIds {
  status: ReminderStatus;
  remindedOn: string | null;
  caseId: string | null;
}

export interface ReminderBatch {
  results: ReminderResult[];
  counts: Record<ReminderStatus, number>;
}

export interface DebtReceivable {
  type: ReceivableType;
  itemId: string;
  reference: string | null;
  period: { start: string; end: string } | null;
  issuedOn: string | null;
  dueDate: string;
  daysOverdue: number;
  total: Money;
  outstanding: Money;
  rent: Money | null;
  charges: Money | null;
}

export interface LastPayment {
  amount: Money | null;
  receivedOn: string;
  method: PaymentMeans | null;
}

export interface NextInstallment {
  dueDate: string;
  amount: Money | null;
}

export interface OnTime {
  onTime: number;
  total: number;
}

export interface TimelineEntry {
  kind: 'due' | 'act' | 'reminder';
  date: string;
  type: TimelineType | ActType;
  amount: Money | null;
  note: string | null;
  reference: string | null;
  author: string | null;
}

export interface DebtorLease extends DebtRow {
  receivables: DebtReceivable[];
  rent: { rent: Money; charges: Money } | null;
  lastPayment: LastPayment | null;
  nextInstallment: NextInstallment | null;
  onTime: OnTime;
  depositHeld: Money;
  guarantors: { partyId: string; name: string | null; endsOn: string | null }[] | null;
  insuredUntil: string | null;
  timeline: TimelineEntry[];
}

export interface DebtorAccount {
  partyId: string;
  partyName: string | null;
  hasAccount: boolean;
  tenantSince: string | null;
  balanceDue: Money;
  oldestDueDate: string | null;
  daysOverdue: number | null;
  lastPayment: LastPayment | null;
  nextInstallment: NextInstallment | null;
  onTime: OnTime;
  leases: DebtorLease[];
}
