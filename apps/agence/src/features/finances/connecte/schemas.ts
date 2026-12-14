import { isCurrency } from "@eguardimmo/api";
import type { Currency } from "@eguardimmo/api";
import { z } from "zod";

const id = z.guid();
const date = z.iso.date();
const month = z.string().regex(/^\d{4}-\d{2}$/);
const count = z.number().int().nonnegative();

export const moneySchema = z.object({
  amount: z.number().int(),
  currency: z.custom<Currency>((value) => typeof value === "string" && isCurrency(value)),
});
export type Money = z.output<typeof moneySchema>;

const option = z.object({ id: z.string(), label: z.string() });
const person = z.object({ id, name: z.string().nullable() });
const leaseRef = z.object({ id, reference: z.string().nullable() });
const unit = z.object({ id, reference: z.string(), property_id: id, property_name: z.string() });
const period = z.object({ start: date, end: date });
const methodSchema = z.enum(["transfer", "cheque", "cash", "direct_debit", "card"]);

const windowMeta = { page: count, per_page: count, total: count, last_page: count, as_of: date };

export const rentRowSchema = z.object({
  id,
  lease: leaseRef,
  unit: unit.extend({ address: z.looseObject({ line1: z.string().nullish(), city: z.string().nullish() }) }).nullable(),
  tenant: person.nullable(),
  mandant: person.nullable(),
  letting_kind: z.enum(["furnished", "unfurnished"]).nullable(),
  period,
  due_date: date,
  status: z.enum(["upcoming", "issued", "partially_paid", "paid"]),
  is_overdue: z.boolean(),
  amounts: z.object({ total: moneySchema, collected: moneySchema, outstanding: moneySchema }),
  notice: z.object({ number: z.string(), issued_on: date }).nullable(),
  receipt: z.object({ id, number: z.string(), issued_on: date }).nullable(),
  receipt_state: z.enum(["not_due", "issued", "on_demand", "pending"]),
});

export const rentOverviewSchema = z.object({
  data: z.array(rentRowSchema),
  meta: z.object({
    ...windowMeta,
    month,
    tabs: z.object({ all: count, unpaid: count, receipts_pending: count }),
    kpis: z.object({
      called: z.object({ amount: moneySchema, count }),
      collected: z.object({ amount: moneySchema, rate_percent: z.number().int().nullable() }),
      outstanding: z.object({ amount: moneySchema, count }),
      receipts: z.object({ issued: count, awaiting_payment: count }),
    }),
    totals: z.object({ called: moneySchema, collected: moneySchema, outstanding: moneySchema }),
    choices: z.object({ mandants: z.array(option), properties: z.array(option), letting_kinds: z.array(z.string()) }),
    due_to_call: count,
  }),
});

export const invoiceRowSchema = z.object({
  id,
  kind: z.enum(["invoice", "credit_note"]),
  number: z.string().nullable(),
  recipient: z.object({ id, name: z.string().nullable(), is_mandant: z.boolean() }),
  subject: z.string().nullable(),
  issued_on: date.nullable(),
  due_on: date.nullable(),
  total_net: moneySchema,
  total_gross: moneySchema,
  outstanding: moneySchema.nullable(),
  status: z.enum(["draft", "issued", "partially_paid", "paid", "cancelled", "discarded"]),
  state: z.enum(["draft", "sent", "overdue", "paid", "cancelled", "credit_note"]),
  sent_at: z.string().nullable(),
  lock_version: z.number().int(),
});

export const invoiceOverviewSchema = z.object({
  data: z.array(invoiceRowSchema),
  meta: z.object({
    ...windowMeta,
    tabs: z.object({ all: count, draft: count, sent: count, overdue: count, paid: count }),
    kpis: z.object({
      invoiced: z.object({ month, amount: moneySchema, count }),
      receivable: z.object({ amount: moneySchema, count }),
      overdue: z.object({ amount: moneySchema, count }),
      drafts: z.object({ amount: moneySchema, count }),
    }),
    totals: z.object({ total_net: moneySchema, total_gross: moneySchema }),
    choices: z.object({ recipients: z.array(option) }),
  }),
});

const fees = z.object({ amount: moneySchema, estimated: z.boolean() });

export const collectionRowSchema = z.object({
  id,
  received_on: date,
  tenant: person.nullable(),
  lease: leaseRef,
  unit: unit.nullable(),
  mandant: person.nullable(),
  method: methodSchema,
  online: z.boolean(),
  reference: z.string().nullable(),
  amount: moneySchema,
  fees: fees.nullable(),
  state: z.enum(["matched", "unmatched", "not_applicable", "rejected"]),
  cancelled_on: date.nullable(),
  cancellation_reason: z.string().nullable(),
  allocations: z.array(z.object({ installment_id: id, period, amount: moneySchema })),
  advance: moneySchema,
});

export const collectionsSchema = z.object({
  data: z.array(collectionRowSchema),
  meta: z.object({
    ...windowMeta,
    period: z.object({ from: date, to: date }),
    tabs: z.object({ received: count, to_reconcile: count, rejected: count }),
    kpis: z.object({
      collected: z.object({ amount: moneySchema, count }),
      called: z.object({ month, amount: moneySchema, collected: moneySchema, rate_percent: z.number().int().nullable() }),
      remaining: z.object({ month, amount: moneySchema, tenants: count }),
      fees: z.object({ amount: moneySchema.nullable(), source: z.enum(["statement", "estimate", "mixed"]).nullable() }),
      to_reconcile: z.object({ count, first: z.object({ id, tenant: z.string().nullable(), method: methodSchema }).nullable() }),
    }),
    totals: z.object({ amount: moneySchema, fees: moneySchema.nullable() }),
    comparison: z.object({ from: date, to: date, amount: moneySchema, count }).nullable(),
    choices: z.object({ mandants: z.array(option), properties: z.array(option), methods: z.array(methodSchema) }),
  }),
});

export const previewSchema = z
  .object({
    data: z.object({
      lease: leaseRef,
      tenant: person.nullable(),
      unit: unit.nullable(),
      mandant: person.nullable(),
      open_installments: z.array(z.object({ id, due_date: date, period, outstanding: moneySchema })),
      due_total: moneySchema,
      default_amount: moneySchema.nullable(),
      amount: moneySchema,
      allocations: z.array(z.object({ installment_id: id, amount: moneySchema })),
      advance: moneySchema,
      remaining_due: moneySchema,
      fees: fees.nullable(),
      owner_share: moneySchema.nullable(),
    }),
  })
  .transform((payload) => payload.data);

export const onlineRowSchema = z.object({
  id,
  created_at: z.string(),
  confirmed_at: z.string().nullable(),
  lease: leaseRef,
  tenant: person,
  unit: unit.nullable(),
  method: z.enum(["card", "direct_debit"]),
  amount: moneySchema,
  fees: z.object({ total: moneySchema, provider: moneySchema, application: moneySchema }).nullable(),
  net: moneySchema.nullable(),
  status: z.enum(["pending", "processing", "succeeded", "failed", "cancelled", "expired"]),
  state: z.enum(["paid", "processing", "failed", "cancelled"]),
  failure_code: z.string().nullable(),
});

export const onlineOverviewSchema = z.object({
  data: z.array(onlineRowSchema),
  meta: z.object({
    ...windowMeta,
    tabs: z.object({ all: count, paid: count, processing: count, failed: count }),
    kpis: z.object({
      paid: z.object({ month, amount: moneySchema, count }),
      processing: z.object({ amount: moneySchema, count }),
      failed: z.object({ month, count, latest: z.object({ id, tenant: z.string().nullable(), method: z.enum(["card", "direct_debit"]), failure_code: z.string().nullable() }).nullable() }),
      fees: z.object({ month, amount: moneySchema, pending_count: count }),
    }),
    choices: z.object({ properties: z.array(option) }),
  }),
});

export type RentOverview = z.output<typeof rentOverviewSchema>;
export type RentRow = z.output<typeof rentRowSchema>;
export type InvoiceOverview = z.output<typeof invoiceOverviewSchema>;
export type InvoiceRow = z.output<typeof invoiceRowSchema>;
export type Collections = z.output<typeof collectionsSchema>;
export type CollectionRow = z.output<typeof collectionRowSchema>;
export type CollectionPreview = z.output<typeof previewSchema>;
export type OnlineOverview = z.output<typeof onlineOverviewSchema>;
export type OnlineRow = z.output<typeof onlineRowSchema>;
