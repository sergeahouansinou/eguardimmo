import { z } from 'zod';
import { CURRENCIES } from '../../../../format/money';

const id = z.guid();
const date = z.iso.date();
const timestamp = z.iso.datetime({ offset: true });
const month = z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/);
const count = z.number().int().nonnegative();
const currency = z.enum(CURRENCIES);
const money = z.object({ amount: z.number().int(), currency });
const reference = z.object({ id, reference: z.string() });
const named = z.object({ id, display_name: z.string() });

export const mandantSchema = z.object({
  id,
  display_name: z.string(),
  type: z.enum(['individual', 'civil_company', 'joint_ownership', 'company']),
  legal_form: z.object({ key: z.string(), label: z.string().nullable() }).nullable(),
  email: z.string().nullable(),
  is_archived: z.boolean(),
});

export const PAYOUT_STATES = ['to_pay', 'in_batch', 'pending', 'blocked', 'nothing_due'] as const;
export const BLOCKED_REASONS = ['active_hold', 'negative_balance', 'no_payout_account'] as const;

const payoutRow = z.object({
  mandant: mandantSchema,
  mandates: z.array(reference),
  unit_count: count,
  collected: money,
  fees: money.nullable(),
  payable: money,
  bank_last4: z.string().nullable(),
  scheduled_on: date.nullable(),
  state: z.enum(PAYOUT_STATES),
  blocked_reason: z.enum(BLOCKED_REASONS).nullable(),
  batch_id: id.nullable(),
});

export const payoutsOverviewSchema = z.object({
  data: z.object({
    month,
    currency,
    available: z.boolean(),
    rows: z.array(payoutRow),
    totals: z.object({ unit_count: count, collected: money, fees: money.nullable(), payable: money }),
    kpis: z.object({
      to_pay: z.object({ payable: money, mandants: count, scheduled_on: date.nullable() }),
      last_run: z.object({ batch_id: id, number: z.string().nullable(), executed_on: date, transfers: count, total: money }).nullable(),
    }),
    unpaid: z.object({ unit_count: count, installments: count, amount: money, units: z.array(reference) }),
    counts: z.object({ to_pay: count, paid: count, blocked: count }),
  }),
});

const pastPayout = z.object({
  id,
  batch_id: id,
  batch_number: z.string().nullable(),
  status: z.enum(['paid', 'returned']),
  executed_on: date.nullable(),
  net: money,
  fees_settled: money,
  bank_last4: z.string().nullable(),
});

export const payoutHistorySchema = z.object({
  data: z.array(pastPayout.extend({ mandant: mandantSchema, bank_reference: z.string().nullable() })),
  meta: z.object({ next_cursor: z.string().nullable() }),
});

export const payoutDetailSchema = z.object({
  data: z.object({
    month,
    currency,
    available: z.boolean(),
    mandant: mandantSchema,
    mandates: z.array(reference),
    unit_count: count,
    scheduled_on: date.nullable(),
    tax_rate_pcm: count,
    units: z.array(
      z.object({
        unit: z
          .object({
            id,
            reference: z.string(),
            property_name: z.string().nullable(),
            unit_type: z.object({ key: z.string(), semantic_key: z.string().nullable() }).nullable(),
            surface_hundredths: count.nullable(),
          })
          .nullable(),
        tenants: z.array(named),
        collected_on: date.nullable(),
        called: money,
        collected: money,
        fees_net: money.nullable(),
        fees_tax: money.nullable(),
        fees: money.nullable(),
        net: money.nullable(),
        fees_on_uncollected: money.nullable(),
      }),
    ),
    totals: z.object({ called: money, collected: money, fees: money.nullable(), net: money.nullable(), fees_on_uncollected: money.nullable() }),
    calculation: z.object({ collected: money, fees_net: money.nullable(), fees_tax: money.nullable(), works: money, net: money.nullable() }),
    beneficiary: z.object({ name: z.string(), bank_last4: z.string().nullable() }),
    previous: z.object({ total: count, items: z.array(pastPayout) }),
    report: z.object({ id, status: z.enum(['draft', 'generated', 'published', 'superseded', 'discarded']), number: z.string().nullable() }).nullable(),
  }),
});

export const batchSummarySchema = z.object({
  data: z.object({
    batch: z.object({
      id,
      number: z.string().nullable(),
      status: z.enum(['draft', 'validated', 'executed', 'cancelled']),
      lock_version: count,
      second_approver_required: z.boolean(),
      created_at: timestamp.nullable(),
      validated_at: timestamp.nullable(),
    }),
    currency,
    scheduled_on: date.nullable(),
    items: z.array(
      z.object({
        id,
        mandant: mandantSchema,
        mandates: z.array(reference),
        unit_count: count,
        bank_last4: z.string().nullable(),
        label: z.string().nullable(),
        net: money,
        fees_settled: money,
        status: z.enum(['included', 'excluded', 'pending', 'paid', 'failed', 'returned']),
        exclusion_reason: z.string().nullable(),
      }),
    ),
    counts: z.object({ transfers: count, mandants: count, units: count }),
    totals: z.object({ net: money, fees_settled: money.nullable() }),
    funds: z.object({ month, collected: money, trust_account_last4: z.string().nullable(), trust_bank: money, required: money, surplus: money }),
    controls: z.object({
      bank_accounts: z.object({ ok: count, total: count }),
      mandates: z.object({ in_force: count, total: count, to_renew: count }),
      funds: z.object({ covered: z.boolean() }),
    }),
  }),
});

const feeKind = z.enum(['percentage', 'flat']);
const feeBase = z.enum(['rent', 'rent_and_charges']);
const taxMode = z.enum(['excl_tax', 'incl_tax']);

export const feesOverviewSchema = z.object({
  data: z.object({
    from: date,
    to: date,
    currency,
    available: z.boolean(),
    tax_rate_pcm: count,
    rows: z.array(
      z.object({
        mandant: mandantSchema,
        mandate: reference,
        unit_count: count,
        term: z
          .object({
            kind: feeKind,
            basis_points: count.nullable(),
            flat_amount: money.nullable(),
            base: feeBase.nullable(),
            tax_mode: taxMode,
            minimum: money,
            payout_day: count.nullable(),
          })
          .nullable(),
        last_month_called: money,
        called: money,
        collected: money,
        fees_net: money.nullable(),
        fees_tax: money.nullable(),
        fees: money.nullable(),
        fees_on_uncollected: money.nullable(),
        uncollected_units: count,
        source: z.enum(['statement', 'estimate', 'mixed']),
        scheduled_on: date.nullable(),
      }),
    ),
    totals: z.object({
      collected: money,
      fees: money.nullable(),
      fees_net: money.nullable(),
      fees_tax: money.nullable(),
      fees_on_uncollected: money.nullable(),
      mandants: count,
      units: count,
      uncollected_units: count,
    }),
    schedule: z.object({ kind: feeKind, basis_points: count.nullable(), base: feeBase.nullable(), tax_mode: taxMode, matching: count, total: count }).nullable(),
  }),
});

const trustAmounts = { deposits: money, advances: money, total: money };
const trustRow = { ...trustAmounts, mandant: mandantSchema, last_movement_on: date.nullable() };
const trustHead = {
  as_of: date,
  currency,
  kpis: z.object({
    held: money,
    trust_bank: money,
    surplus: money,
    covered: z.boolean(),
    deposits: z.object({ amount: money, lease_count: count }),
    guarantee: z.object({ amount: money, provider: z.string().nullable(), used_basis_points: count }).nullable(),
    bank: z.object({ last4: z.string().nullable(), bank_name: z.string().nullable(), reconciled_on: date.nullable(), difference: money.nullable() }).nullable(),
  }),
  counts: z.object({ mandants: count, leases: count }),
};

export const trustBalancesSchema = z.object({
  data: z.discriminatedUnion('group', [
    z.object({
      ...trustHead,
      group: z.literal('mandant'),
      rows: z.array(z.object({ ...trustRow, payable: money })),
      totals: z.object({ ...trustAmounts, payable: money }),
    }),
    z.object({
      ...trustHead,
      group: z.literal('lease'),
      rows: z.array(z.object({ ...trustRow, lease: reference, units: z.array(reference), tenants: z.array(named) })),
      totals: z.object(trustAmounts),
    }),
  ]),
});

export const CLOSING_BLOCKERS = ['trust_funds_gap', 'payouts_in_transit_mismatch', 'bank_reconciliation_missing', 'bank_reconciliation_stale'] as const;
const blockers = z.array(z.enum(CLOSING_BLOCKERS));
const step = <K extends string, F extends z.ZodRawShape>(key: K, facts: F) => z.object({ key: z.literal(key), done: z.boolean(), facts: z.object(facts) });

export const closingChecklistSchema = z.object({
  data: z.object({
    month,
    currency,
    closed: z.boolean(),
    ended: z.boolean(),
    closed_through: date.nullable(),
    blockers,
    progress: z.object({ done: count, total: count }),
    steps: z.array(
      z.discriminatedUnion('key', [
        step('rents_called', { installments: count, upcoming: count, amount: money }),
        step('fees_computed', { fees: money.nullable() }),
        step('collections_reconciled', { unmatched_lines: count, blockers }),
        step('arrears_followed', { tenants_late: count, leases_late: count, leases_without_case: count, recovery_cases: count, formal_notices: count }),
        step('reports_generated', { to_generate: count, draft: count, generated: count, published: count }),
        step('payouts_prepared', { to_prepare: count, to_prepare_amount: money, scheduled_on: date.nullable(), transfers: count, transfers_amount: money }),
        step('funds_checked', { covered: z.boolean(), surplus: money, reconciled_on: date.nullable() }),
        step('period_locked', { closed_through: date.nullable() }),
      ]),
    ),
  }),
});

export type Mandant = z.infer<typeof mandantSchema>;
export type PayoutsOverview = z.infer<typeof payoutsOverviewSchema>['data'];
export type PayoutRow = PayoutsOverview['rows'][number];
export type PayoutHistory = z.infer<typeof payoutHistorySchema>;
export type PayoutDetail = z.infer<typeof payoutDetailSchema>['data'];
export type BatchSummary = z.infer<typeof batchSummarySchema>['data'];
export type FeesOverview = z.infer<typeof feesOverviewSchema>['data'];
export type TrustBalances = z.infer<typeof trustBalancesSchema>['data'];
export type TrustGroup = TrustBalances['group'];
export type ClosingChecklist = z.infer<typeof closingChecklistSchema>['data'];
export type ClosingStep = ClosingChecklist['steps'][number];
