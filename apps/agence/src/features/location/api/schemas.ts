import { z } from "zod";

const id = z.guid();
const date = z.iso.date();
const count = z.number().int().nonnegative();

export const moneySchema = z.object({ amount: z.number().int(), currency: z.string().length(3) });
const party = z.object({ id, display_name: z.string() });
const option = z.object({ id: z.string(), label: z.string() });
const reference = z.object({ id, reference: z.string() });
const address = z.object({ line1: z.string(), line2: z.string().nullish(), postal_code: z.string().nullish(), city: z.string(), country: z.string() });

export const unitSchema = z.object({
  id,
  reference: z.string(),
  property: z.object({ id, name: z.string() }),
  address,
  unit_type: z.object({ key: z.string(), semantic_key: z.string().nullable() }),
  surface_hundredths: count.nullable(),
  floor: z.number().int().nullable(),
});

const rent = z.object({ rent: moneySchema, charges: moneySchema, vat: moneySchema, total: moneySchema, deposit: moneySchema.nullable() });
const debt = z.object({ amount: moneySchema, oldest_due_date: date, days_late: z.number().int(), installments: count });
const insurance = z.object({ state: z.enum(["covered", "missing", "expired", "not_required"]), until: date.nullable() });

export const leasePhaseSchema = z.enum(["draft", "upcoming", "running", "notice", "ended"]);
export const leaseStateSchema = z.enum(["up_to_date", "late", "notice", "upcoming", "ended", "draft"]);
export const lettingSchema = z.enum(["furnished", "unfurnished"]);

const leaseRow = z.object({
  id,
  reference: z.string(),
  phase: leasePhaseSchema,
  state: leaseStateSchema,
  letting: lettingSchema.nullable(),
  regime_key: z.string(),
  start_date: date,
  end_date: date.nullable(),
  departure_on: date.nullable(),
  currency: z.string(),
  is_archived: z.boolean(),
  unit: unitSchema.nullable(),
  tenants: z.array(party),
  mandant: party.nullable(),
  rent: rent.nullable(),
  debt: debt.nullable(),
  next_revision_on: date.nullable(),
  insurance,
});

const meta = z.object({ page: count, per_page: count, total: count, last_page: count, as_of: date });
const briefLease = z.object({ id, reference: z.string(), tenants: z.array(z.string()), on: date.nullable() });

export const leaseListSchema = z.object({
  data: z.array(leaseRow),
  meta,
  counts: z.object({ running: count, late: count, notice: count, to_revise: count, ended: count, upcoming: count, draft: count, archived: count, all: count }),
  kpis: z.object({
    running: z.object({ total: count, furnished: count, unfurnished: count, other: count }),
    revisions: z.object({ count, within_days: count, leases: z.array(briefLease) }),
    ending: z.object({ count, within_months: count, leases: z.array(briefLease) }),
    debt: z.object({ count, amount: moneySchema }),
  }),
  facets: z.object({ mandants: z.array(option), properties: z.array(option), tenants: z.array(option) }),
});

export const feeSchema = z.object({
  kind: z.enum(["percentage", "flat"]),
  basis_points: count.nullable(),
  flat_amount: moneySchema.nullable(),
  base: z.enum(["rent", "rent_and_charges"]).nullable(),
  tax_mode: z.enum(["excl_tax", "incl_tax"]),
});

const mandate = z.object({ id, reference: z.string(), status: z.enum(["draft", "active", "suspended", "terminated", "expired"]), fee: feeSchema });
const paidAmount = z.object({ received_on: date, amount: moneySchema.nullable() });
const dueAmount = z.object({ due_date: date, amount: moneySchema.nullable() });

// PHP sérialise un tableau associatif vide en `[]` et non en `{}`.
const settledDates = z.union([z.record(z.string(), date), z.array(z.never()).transform((): Record<string, string> => ({}))]);

export const leaseDetailSchema = z.object({
  data: leaseRow.extend({
    tenants: z.array(party.extend({ portal_active: z.boolean() })),
    guarantors: z.array(party),
    mandate: mandate.nullable(),
    duration_months: z.number().int(),
    tacit_renewal: z.boolean(),
    due_day: z.number().int(),
    periodicity: z.enum(["monthly", "quarterly", "semiannual", "annual"]),
    billing_timing: z.enum(["advance", "arrears"]),
    payment_method: z.enum(["transfer", "direct_debit", "card", "cheque", "cash"]).nullable(),
    revision_index: z.string().nullable(),
    signed_on: date.nullable(),
    has_signed_file: z.boolean(),
    notice: z.object({ received_on: date, departure_on: date.nullable(), given_by: z.enum(["tenant", "landlord"]).nullable(), months: z.number().int().nullable() }).nullable(),
    deposit_held: moneySchema.nullable(),
    last_payment: paidAmount.nullable(),
    next_due: dueAmount.nullable(),
    installments: z.object({ total: count, paid: count, unpaid: count, settled_on: settledDates }),
    counts: z.object({ documents: count, inspections: count }),
  }),
});

export const noticeStateSchema = z.enum(["to_validate", "acknowledged", "in_progress", "done"]);

const noticeRow = z.object({
  id,
  notice_request_id: id.nullable(),
  state: noticeStateSchema,
  lease: reference,
  tenants: z.array(party),
  unit: unitSchema.nullable(),
  mandant: party.nullable(),
  received_on: date,
  departure_on: date.nullable(),
  given_by: z.enum(["tenant", "landlord"]).nullable(),
  reason_key: z.string().nullable(),
  notice_months: z.number().int().nullable(),
  submitted_by: z.string().nullable(),
  exit_inspection: z.object({ id, performed_on: date, published_on: z.string().nullable() }).nullable(),
});

export const noticeListSchema = z.object({
  data: z.array(noticeRow),
  meta,
  counts: z.object({ current: count, to_validate: count, done: count, all: count }),
  kpis: z.object({
    current: z.object({ count, last_departure_on: date.nullable() }),
    to_validate: z.object({ count, first_tenant: z.string().nullable() }),
    listings_to_publish: z.object({ count, units: z.array(reference) }),
    inspections_to_plan: z.object({ count }),
  }),
  facets: z.object({ mandants: z.array(option), properties: z.array(option) }),
});

export const inspectionKindSchema = z.enum(["entry", "exit"]);
export const inspectionPerformerSchema = z.enum(["parties", "agent", "bailiff"]);

const inspectionRow = z.object({
  id,
  kind: inspectionKindSchema,
  performed_on: date,
  performed_by: inspectionPerformerSchema,
  recorded_by: z.object({ id, name: z.string() }).nullable(),
  signatories: count,
  state: z.enum(["signed", "unsigned"]),
  published_on: z.string().nullable(),
  lease: reference,
  tenants: z.array(party),
  unit: unitSchema.nullable(),
});

export const inspectionListSchema = z.object({
  data: z.array(inspectionRow),
  meta,
  counts: z.object({ all: count, signed: count, unsigned: count }),
  facets: z.object({ properties: z.array(option) }),
});

export const unitContextSchema = z.object({
  data: z.object({
    lease: z.object({ id, reference: z.string(), departure_on: date.nullable() }).nullable(),
    tenants: z.array(party),
    mandate: z.object({ id, reference: z.string(), mandant: party, fee: feeSchema }).nullable(),
  }),
});

export const leaseDocumentsSchema = z.object({
  data: z.array(
    z.object({
      id,
      kind: z.enum(["mandate", "lease", "diagnostic", "photo", "other"]),
      created_at: z.string(),
      file: z.object({ id, name: z.string() }),
    }),
  ),
});

export const sharedDocumentsSchema = z.object({ data: z.array(z.object({ id, stored_file_id: id, revoked_at: z.string().nullable() })) });

export type ApiMoney = z.infer<typeof moneySchema>;
export type ApiUnit = z.infer<typeof unitSchema>;
export type LeasePhase = z.infer<typeof leasePhaseSchema>;
export type LeaseState = z.infer<typeof leaseStateSchema>;
export type LeaseList = z.infer<typeof leaseListSchema>;
export type LeaseRow = LeaseList["data"][number];
export type LeaseDetail = z.infer<typeof leaseDetailSchema>["data"];
export type ApiFee = z.infer<typeof feeSchema>;
export type NoticeList = z.infer<typeof noticeListSchema>;
export type NoticeRow = NoticeList["data"][number];
export type InspectionList = z.infer<typeof inspectionListSchema>;
export type InspectionRow = InspectionList["data"][number];
export type UnitContext = z.infer<typeof unitContextSchema>["data"];
