import { z } from "zod";
import { moneySchema } from "@/features/org/schemas";
import { JOURNALS, accountSchema } from "../schemas";

const isoDay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);
const count = z.number().int().nonnegative();
const partySchema = z.object({ id: z.string(), name: z.string().nullable() });

export const lineSchema = z
  .object({
    id: z.string().min(1),
    entry_id: z.string().min(1),
    reference: z.string(),
    date: isoDay,
    journal: z.enum(JOURNALS),
    label: z.string(),
    account: z.object({ id: z.string(), code: z.string(), label: z.string(), role: z.string() }),
    party: partySchema.nullable(),
    lease_id: z.string().nullable(),
    debit: moneySchema,
    credit: moneySchema,
    balance: moneySchema.nullable(),
    match: z.object({ id: z.string(), code: z.string() }).nullable(),
    is_reversal: z.boolean(),
  })
  .transform(({ entry_id, lease_id, is_reversal, ...line }) => ({ ...line, entryId: entry_id, leaseId: lease_id, isReversal: is_reversal }));
export type JournalLine = z.output<typeof lineSchema>;

const groupSchema = z
  .object({ party: partySchema.nullable(), debit: moneySchema, credit: moneySchema, opening_balance: moneySchema, closing_balance: moneySchema, lease_ids: z.array(z.string()) })
  .transform((group) => ({ party: group.party, debit: group.debit, credit: group.credit, opening: group.opening_balance, closing: group.closing_balance, leaseIds: group.lease_ids }));
export type LineGroup = z.output<typeof groupSchema>;

const pageMeta = { page: z.number().int(), per_page: z.number().int(), total: count, debit: moneySchema, credit: moneySchema };

export const linesResponse = z
  .object({
    data: z.object({ lines: z.array(lineSchema), groups: z.array(groupSchema) }),
    meta: z.object({ ...pageMeta, journals: z.record(z.string(), count) }),
  })
  .transform(({ data, meta }) => ({ ...data, page: meta.page, perPage: meta.per_page, total: meta.total, debit: meta.debit, credit: meta.credit, journals: meta.journals }));
export type LinesPage = z.output<typeof linesResponse>;

export const summaryResponse = z
  .object({
    data: z.object({
      as_of: isoDay,
      tenant_debts: z.object({ amount: moneySchema, debtor_accounts: count }),
      owner_payable: moneySchema,
      trust_bank: moneySchema,
      unmatched: z.object({ count, since: isoDay.nullable() }),
    }),
  })
  .transform(({ data }) => ({
    asOf: data.as_of,
    tenantDebts: data.tenant_debts.amount,
    debtorAccounts: data.tenant_debts.debtor_accounts,
    ownerPayable: data.owner_payable,
    trustBank: data.trust_bank,
    unmatched: data.unmatched,
  }));
export type LedgerSummary = z.output<typeof summaryResponse>;

export const partiesResponse = z
  .object({
    data: z.array(z.object({ party: partySchema, balance: moneySchema })),
    meta: z.object({ total: count }),
  })
  .transform(({ data, meta }) => ({ items: data, total: meta.total }));
export type PartiesPage = z.output<typeof partiesResponse>;

const movementSchema = z.object({ opening_balance: moneySchema, debit: moneySchema, credit: moneySchema, closing_balance: moneySchema });

export const balancesResponse = z
  .object({ data: z.array(z.object({ movements: z.array(movementSchema).optional() }).loose()) })
  .transform(({ data }) =>
    data.map((raw) => ({
      ...accountSchema.parse(raw),
      movements: (raw.movements ?? []).map((movement) => ({ opening: movement.opening_balance, debit: movement.debit, credit: movement.credit, closing: movement.closing_balance })),
    })),
  );
export type AccountBalance = z.output<typeof balancesResponse>[number];

export const leaseMovementsResponse = z
  .object({
    data: z.object({
      opening_balance: moneySchema,
      debit: moneySchema,
      credit: moneySchema,
      closing_balance: moneySchema,
      summary: z.object({ as_of: isoDay, balance: moneySchema, called: moneySchema, paid: moneySchema, deposit_held: moneySchema, last_payment_on: isoDay.nullable() }),
      lines: z.array(lineSchema),
    }),
    meta: z.object(pageMeta),
  })
  .transform(({ data, meta }) => ({
    opening: data.opening_balance,
    debit: data.debit,
    credit: data.credit,
    closing: data.closing_balance,
    summary: {
      asOf: data.summary.as_of,
      balance: data.summary.balance,
      called: data.summary.called,
      paid: data.summary.paid,
      depositHeld: data.summary.deposit_held,
      lastPaymentOn: data.summary.last_payment_on,
    },
    lines: data.lines,
    page: meta.page,
    perPage: meta.per_page,
    total: meta.total,
    filteredDebit: meta.debit,
    filteredCredit: meta.credit,
  }));
export type LeaseMovements = z.output<typeof leaseMovementsResponse>;

export const payoutDateResponse = z
  .object({ data: z.object({ kpis: z.object({ to_pay: z.object({ scheduled_on: isoDay.nullable() }) }) }) })
  .transform(({ data }) => data.kpis.to_pay.scheduled_on);

export const trustOverviewResponse = z
  .object({ data: z.object({ account: z.object({ ledger_role: z.string() }).nullable(), last_reconciled_on: isoDay.nullable() }) })
  .transform(({ data }) => ({ hasTrustAccount: data.account?.ledger_role === "trust_bank", lastReconciledOn: data.last_reconciled_on }));
export type TrustReconciliation = z.output<typeof trustOverviewResponse>;
