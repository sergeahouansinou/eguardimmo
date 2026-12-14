import { z } from "zod";

const id = z.guid();
const date = z.iso.date();
const count = z.number().int().nonnegative();
const money = z.object({ amount: z.number().int(), currency: z.string().length(3) });
const address = z.object({ line1: z.string(), line2: z.string().nullish(), postal_code: z.string().nullish(), city: z.string(), country: z.string() });

export const mandantTypeSchema = z.enum(["individual", "civil_company", "joint_ownership", "company"]);
export const mandateStateSchema = z.enum(["active", "to_renew", "suspended", "notice", "draft", "ended"]);

const mandant = z.object({
  id,
  display_name: z.string(),
  type: mandantTypeSchema,
  legal_form: z.object({ key: z.string(), label: z.string().nullable() }).nullable(),
  email: z.string().nullable(),
  is_archived: z.boolean(),
});

const unit = z.object({
  id,
  reference: z.string(),
  property: z.object({ id, name: z.string() }),
  address,
  unit_type: z.object({ key: z.string(), semantic_key: z.string().nullable() }),
  surface_hundredths: count.nullable(),
});

const tenant = z.object({ id, display_name: z.string() });
const lease = z.object({ id, reference: z.string() });
const debt = z.object({ amount: money, oldest_due_date: date, days_late: z.number().int(), installments: count });

const letting = z.object({
  unit,
  lease: lease.nullable(),
  tenants: z.array(tenant),
  rent_total: money.nullable(),
  state: z.enum(["up_to_date", "debt", "vacant"]),
  debt: debt.nullable(),
});

const fee = z.object({
  kind: z.enum(["percentage", "flat"]),
  basis_points: count.nullable(),
  flat_amount: money.nullable(),
  base: z.enum(["rent", "rent_and_charges"]).nullable(),
  tax_mode: z.enum(["excl_tax", "incl_tax"]),
});

const payout = z.object({
  id,
  batch: z.object({ id, number: z.string().nullable() }),
  status: z.enum(["pending", "paid", "returned"]),
  execution_on: date.nullable(),
  executed_on: date.nullable(),
  net: money,
  fees_settled: money,
  bank_last4: z.string().nullable(),
});

const document = z.object({
  kind: z.enum(["signed_mandate", "mandate", "amendment", "diagnostic", "insurance", "other", "management_report"]),
  name: z.string(),
  date,
  mandate_id: id.nullable(),
  file_id: id.nullable(),
  report_id: id.nullable(),
  is_shared: z.boolean(),
});

const meta = z.object({ page: z.number().int(), per_page: z.number().int(), total: count, last_page: z.number().int(), as_of: date });

export const mandantListSchema = z.object({
  data: z.array(
    z.object({
      mandant,
      state: z.enum(["active", "to_renew", "draft", "archived"]),
      mandate: z.object({ id, reference: z.string(), end_date: date.nullable() }),
      running_mandate_count: count,
      unit_count: count,
      monthly_rent: money,
      payable: money.nullable(),
      debt: money.nullable(),
      iban_last4: z.string().nullable(),
    }),
  ),
  meta,
  counts: z.object({ all: count, active: count, renewal: count, no_iban: count, archived: count }),
  kpis: z.object({
    mandants: z.object({ total: count, by_type: z.object({ individual: count, civil_company: count, joint_ownership: count, company: count }) }),
    monthly_rent: z.object({ amount: money, unit_count: count }),
    payable: z.object({ amount: money.nullable(), next_payout_on: date.nullable() }),
    renewals: z.object({ count, before: date.nullable() }),
  }),
  facets: z.object({ cities: z.array(z.string()), types: z.array(mandantTypeSchema) }),
});

export const mandantOverviewSchema = z.object({
  data: z.object({
    mandant: mandant.extend({ phone: z.string().nullable(), address: address.nullable(), since: date.nullable(), iban_last4: z.string().nullable() }),
    counts: z.object({ units: count, mandates: count, payouts: count, documents: count }),
    month: z.object({
      month: z.string(),
      called: money,
      collected: money,
      fees_estimate: z.object({ net: money, tax: money, total: money, minimum_applied: z.boolean() }).nullable(),
    }),
    payable: z.object({ amount: money, in_transit: money, next_payout_on: date.nullable() }).nullable(),
    overdue: z.object({ total: money, items: z.array(debt.extend({ unit, lease, tenants: z.array(tenant) })) }),
    units: z.array(letting.extend({ mandate: z.object({ id, reference: z.string() }), collected: money })),
    mandates: z.array(z.object({ id, reference: z.string(), state: mandateStateSchema, start_date: date, end_date: date.nullable(), unit_count: count, fee: fee.nullable(), payout_day: count.nullable() })),
    payouts: z.array(payout),
    documents: z.array(document),
  }),
});

export const mandateListSchema = z.object({
  data: z.array(
    z.object({
      id,
      reference: z.string(),
      status: z.string(),
      state: mandateStateSchema,
      mandant,
      unit_count: count,
      monthly_rent: money,
      fee: fee.nullable(),
      payout_day: count.nullable(),
      start_date: date,
      end_date: date.nullable(),
      tacit_renewal: z.boolean(),
      is_archived: z.boolean(),
    }),
  ),
  meta,
  counts: z.object({ all: count, active: count, renewal: count, ended: count, draft: count }),
  kpis: z.object({
    active: z.object({ count, unit_count: count }),
    fee: z.object({ uniform: z.boolean(), value: fee.nullable() }),
    renewals: z.object({ count, items: z.array(z.object({ id, reference: z.string(), end_date: date.nullable() })) }),
  }),
  facets: z.object({ cities: z.array(z.string()), mandants: z.array(z.object({ id, label: z.string() })) }),
});

export const mandateOverviewSchema = z.object({
  data: z.object({
    mandate: z.object({ id, reference: z.string(), state: mandateStateSchema, start_date: date, end_date: date.nullable(), months_remaining: z.number().int().nullable(), unit_count: count, monthly_rent: money }),
    mandant: mandant.extend({ iban_last4: z.string().nullable(), payable: z.object({ amount: money, next_payout_on: date.nullable() }).nullable() }),
    agency: z.object({ legal_name: z.string().nullable(), guarantee_provider: z.string().nullable(), professional_card_number: z.string().nullable() }),
    units: z.array(letting),
    counts: z.object({ units: count, payouts: count, documents: count, history: count }),
    documents: z.array(document),
    payouts: z.array(payout),
    history: z.array(
      z.object({
        type: z.enum(["signed", "amended", "unit_added", "unit_ended", "notice_given", "end", "payout_executed"]),
        date,
        unit_id: id.nullable(),
        amount: money.nullable(),
        batch_number: z.string().nullable(),
      }),
    ),
  }),
});

export const terminationPreviewSchema = z.object({
  data: z.object({
    mandate: z.object({ id, reference: z.string(), end_date: date.nullable() }),
    notice_months: count,
    notice_given_on: date,
    earliest_effective_on: date,
    effective_on: date,
    fees_due_until: date,
    final_payout_on: date.nullable(),
    leases: z.array(z.object({ id, reference: z.string(), units: z.array(unit), tenants: z.array(tenant), overdue: money, deposit_held: money })),
    totals: z.object({ lease_count: count, overdue: money, deposits_held: money }),
    payable: money.nullable(),
    pending_payouts: z.array(payout),
  }),
});

export type ReportingMoney = z.infer<typeof money>;
export type ReportingAddress = z.infer<typeof address>;
export type ReportingMandantType = z.infer<typeof mandantTypeSchema>;
export type ReportingMandateState = z.infer<typeof mandateStateSchema>;
export type ReportingFee = z.infer<typeof fee>;
export type ReportingPayout = z.infer<typeof payout>;
export type ReportingDocument = z.infer<typeof document>;
export type ReportingUnit = z.infer<typeof unit>;
export type MandantList = z.infer<typeof mandantListSchema>;
export type MandantListRow = MandantList["data"][number];
export type MandantOverview = z.infer<typeof mandantOverviewSchema>["data"];
export type MandateList = z.infer<typeof mandateListSchema>;
export type MandateListRow = MandateList["data"][number];
export type MandateOverview = z.infer<typeof mandateOverviewSchema>["data"];
export type TerminationPreview = z.infer<typeof terminationPreviewSchema>["data"];
