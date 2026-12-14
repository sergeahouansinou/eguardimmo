import { z } from 'zod';
import { apiMoneySchema } from '../../rent/api/rentSchemas';
import { DEBT_BUCKETS, DEBT_SEGMENTS, NEXT_STEPS, REMINDER_STATUSES, TIMELINE_TYPES } from '../debtModel';
import { CASE_STATUSES, RECEIVABLE_TYPES } from '../model';

const id = z.guid();
const isoDate = z.iso.date();
const count = z.number().int().nonnegative();
const money = apiMoneySchema;

export const apiAddressSchema = z.object({
  line1: z.string(),
  line2: z.string().nullable().optional(),
  postal_code: z.string().nullable(),
  city: z.string(),
  country: z.string(),
});

const rowFields = {
  party: z.object({ id, name: z.string().nullable() }),
  lease: z.object({ id, reference: z.string() }),
  unit: z.object({ id, reference: z.string(), address: apiAddressSchema, property: z.object({ id, name: z.string() }) }).nullable(),
  mandant: z.object({ party_id: id, name: z.string().nullable() }).nullable(),
  outstanding: money,
  items: count,
  oldest_due_date: isoDate.nullable(),
  days_overdue: count.nullable(),
  has_account: z.boolean(),
  reminders: z.object({ count, last_on: isoDate.nullable() }),
  next_step: z.enum(NEXT_STEPS).nullable(),
  case: z.object({ id, number: z.string(), status: z.enum(CASE_STATUSES), closed_on: isoDate.nullable(), procedure: z.boolean() }).nullable(),
};

export const apiDebtRowSchema = z.object(rowFields);

const part = { outstanding: money, items: count, debts: count };

export const apiDebtsResponse = z.object({
  data: z.array(apiDebtRowSchema),
  meta: z.object({
    as_of: isoDate,
    page: count,
    per_page: count,
    total: count,
    total_outstanding: money,
    tabs: z.object({ current: count, plan: count, procedure: count, settled: count }),
    summary: z.object({
      total: money,
      debts: count,
      tenants: count,
      mandants: count,
      buckets: z.array(z.object({ bucket: z.enum(DEBT_BUCKETS), ...part })),
      distribution: z.array(z.object({ segment: z.enum(DEBT_SEGMENTS), ...part })),
      unassigned: z.object({ items: count, outstanding: money }),
    }),
    choices: z.object({
      mandants: z.array(z.object({ party_id: id, name: z.string().nullable() })),
      properties: z.array(z.object({ id, name: z.string() })),
    }),
  }),
});

const method = z.enum(['transfer', 'cheque', 'cash', 'direct_debit', 'card']);
const lastPayment = z.object({ amount: money.nullable(), received_on: isoDate, method: method.nullable() }).nullable();
const nextInstallment = z.object({ due_date: isoDate, amount: money.nullable() }).nullable();
const onTime = z.object({ on_time: count, total: count });

const apiDebtorLeaseSchema = z.object({
  ...rowFields,
  receivables: z.array(
    z.object({
      type: z.enum(RECEIVABLE_TYPES),
      item_id: id,
      reference: z.string().nullable(),
      period: z.object({ start: isoDate, end: isoDate }).nullable(),
      issued_on: isoDate.nullable(),
      due_date: isoDate,
      days_overdue: count,
      total: money,
      outstanding: money,
      rent: money.nullable(),
      charges: money.nullable(),
    }),
  ),
  rent: z.object({ rent: money, charges: money }).nullable(),
  last_payment: lastPayment,
  next_installment: nextInstallment,
  on_time: onTime,
  deposit_held: money,
  guarantors: z.array(z.object({ party_id: id, name: z.string().nullable(), ends_on: isoDate.nullable() })).nullable(),
  insured_until: isoDate.nullable(),
  timeline: z.array(
    z.object({
      kind: z.enum(['due', 'act', 'reminder']),
      date: isoDate,
      type: z.enum(TIMELINE_TYPES),
      amount: money.nullable(),
      note: z.string().nullable(),
      reference: z.string().nullable(),
      author: z.string().nullable(),
    }),
  ),
});

export const apiDebtorAccountResponse = z.object({
  data: z.object({
    party: z.object({ id, name: z.string().nullable() }),
    has_account: z.boolean(),
    tenant_since: isoDate.nullable(),
    balance_due: money,
    oldest_due_date: isoDate.nullable(),
    days_overdue: count.nullable(),
    last_payment: lastPayment,
    next_installment: nextInstallment,
    on_time: onTime,
    leases: z.array(apiDebtorLeaseSchema),
  }),
});

export const apiReminderResponse = z.object({
  data: z.array(z.object({ lease_id: id, party_id: id, status: z.enum(REMINDER_STATUSES), reminded_on: isoDate.nullable(), case_id: id.nullable() })),
  meta: z.object({ queued: count, already_reminded: count, no_account: count, nothing_due: count }),
});

export type ApiAddress = z.infer<typeof apiAddressSchema>;
export type ApiDebtRow = z.infer<typeof apiDebtRowSchema>;
export type ApiDebts = z.infer<typeof apiDebtsResponse>;
export type ApiDebtorAccount = z.infer<typeof apiDebtorAccountResponse>['data'];
export type ApiReminders = z.infer<typeof apiReminderResponse>;
