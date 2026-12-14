import { IDS, eur } from '../api/responses.fixtures';

export const OVERVIEW_IDS = {
  unit: '01a1ee5a-0bb7-73fa-a273-ea6cbd9ab100',
  unitB: '01a1ee5a-0bb7-73fa-a273-ea6cbd9ab101',
  lease: '01a1ee5a-0bb7-73fa-a273-ea6cbd9ab102',
  tenant: '01a1ee5a-0bb7-73fa-a273-ea6cbd9ab103',
  report: '01a1ee5a-0bb7-73fa-a273-ea6cbd9ab104',
  pastItem: '01a1ee5a-0bb7-73fa-a273-ea6cbd9ab105',
};

export const mandantAwa = { id: IDS.mandantA, display_name: 'Awa Diallo', type: 'individual', legal_form: null, email: 'awa@example.test', is_archived: false };
export const mandantSci = { id: IDS.mandantB, display_name: 'SCI Les Tilleuls', type: 'civil_company', legal_form: { key: 'sci', label: 'SCI' }, email: null, is_archived: false };

const mandateA = { id: IDS.mandate, reference: 'MAN-2026-0001' };
const mandateB = { id: IDS.invoice, reference: 'MAN-2026-0002' };

const payoutRow = (overrides: Record<string, unknown>) => ({
  mandant: mandantAwa,
  mandates: [mandateA],
  unit_count: 2,
  collected: eur(120000),
  fees: eur(9600),
  payable: eur(120000),
  bank_last4: '4321',
  scheduled_on: '2026-12-05',
  state: 'to_pay',
  blocked_reason: null,
  batch_id: null,
  ...overrides,
});

const payouts = (overrides: Record<string, unknown>) => ({
  month: '2026-11',
  currency: 'EUR',
  available: true,
  rows: [
    payoutRow({}),
    payoutRow({ mandant: mandantSci, mandates: [mandateB], unit_count: 1, collected: eur(80000), fees: eur(6400), payable: eur(80000), bank_last4: null, state: 'blocked', blocked_reason: 'no_payout_account' }),
  ],
  totals: { unit_count: 3, collected: eur(200000), fees: eur(16000), payable: eur(200000) },
  kpis: {
    to_pay: { payable: eur(120000), mandants: 1, scheduled_on: '2026-12-05' },
    last_run: { batch_id: IDS.batchValidated, number: 'RV-2026-0001', executed_on: '2026-11-05', transfers: 2, total: eur(180400) },
  },
  unpaid: { unit_count: 1, installments: 2, amount: eur(90000), units: [{ id: OVERVIEW_IDS.unit, reference: 'Studio 4' }] },
  counts: { to_pay: 1, paid: 3, blocked: 1 },
  ...overrides,
});

export const payoutsOverview = { data: payouts({}) };
export const payoutsOverviewEmpty = {
  data: payouts({
    rows: [],
    totals: { unit_count: 0, collected: eur(0), fees: eur(0), payable: eur(0) },
    kpis: { to_pay: { payable: eur(0), mandants: 0, scheduled_on: null }, last_run: null },
    unpaid: { unit_count: 0, installments: 0, amount: eur(0), units: [] },
    counts: { to_pay: 0, paid: 0, blocked: 0 },
  }),
};

export const payoutHistory = {
  data: [
    {
      id: OVERVIEW_IDS.pastItem,
      batch_id: IDS.batchValidated,
      batch_number: 'RV-2026-0001',
      mandant: mandantAwa,
      status: 'paid',
      net: eur(101200),
      fees_settled: eur(9600),
      bank_last4: '4321',
      executed_on: '2026-11-05',
      bank_reference: 'VIR-20261105-01',
    },
  ],
  meta: { next_cursor: null },
};

export const payoutDetail = {
  data: {
    month: '2026-11',
    currency: 'EUR',
    available: true,
    mandant: mandantAwa,
    mandates: [mandateA],
    unit_count: 2,
    scheduled_on: '2026-12-05',
    tax_rate_pcm: 20000,
    units: [
      {
        unit: { id: OVERVIEW_IDS.unit, reference: 'Apt 3B', property_name: 'Résidence Les Acacias', unit_type: { key: 'apartment', semantic_key: 'apartment' }, surface_hundredths: 6400 },
        tenants: [{ id: OVERVIEW_IDS.tenant, display_name: 'Karim Benali' }],
        collected_on: '2026-11-04',
        called: eur(75000),
        collected: eur(75000),
        fees_net: eur(5000),
        fees_tax: eur(1000),
        fees: eur(6000),
        net: eur(69000),
        fees_on_uncollected: eur(0),
      },
      {
        unit: { id: OVERVIEW_IDS.unitB, reference: 'Studio 4', property_name: 'Résidence Les Acacias', unit_type: null, surface_hundredths: null },
        tenants: [],
        collected_on: '2026-11-06',
        called: eur(65000),
        collected: eur(45000),
        fees_net: eur(3000),
        fees_tax: eur(600),
        fees: eur(3600),
        net: eur(41400),
        fees_on_uncollected: eur(1600),
      },
    ],
    totals: { called: eur(140000), collected: eur(120000), fees: eur(9600), net: eur(110400), fees_on_uncollected: eur(1600) },
    calculation: { collected: eur(120000), fees_net: eur(8000), fees_tax: eur(1600), works: eur(3600), net: eur(106800) },
    beneficiary: { name: 'Awa Diallo', bank_last4: '4321' },
    previous: {
      total: 5,
      items: [{ id: OVERVIEW_IDS.pastItem, batch_id: IDS.batchValidated, batch_number: 'RV-2026-0001', status: 'paid', executed_on: '2026-11-05', net: eur(101200), fees_settled: eur(9600), bank_last4: '4321' }],
    },
    report: { id: OVERVIEW_IDS.report, status: 'published', number: 'CR-2026-0012' },
  },
};

const summaryItem = (overrides: Record<string, unknown>) => ({
  id: IDS.itemA,
  mandant: mandantAwa,
  mandates: [mandateA],
  unit_count: 2,
  bank_last4: '4321',
  label: null,
  net: eur(106800),
  fees_settled: eur(9600),
  status: 'included',
  exclusion_reason: null,
  ...overrides,
});

const summary = (status: 'draft' | 'validated', id: string) => ({
  data: {
    batch: {
      id,
      number: status === 'draft' ? null : 'RV-2026-0001',
      status,
      lock_version: status === 'draft' ? 3 : 4,
      second_approver_required: status !== 'draft',
      created_at: '2026-11-16T09:00:00+00:00',
      validated_at: status === 'draft' ? null : '2026-11-16T10:00:00+00:00',
    },
    currency: 'EUR',
    scheduled_on: '2026-12-05',
    items:
      status === 'draft'
        ? [summaryItem({}), summaryItem({ id: IDS.itemB, mandant: mandantSci, mandates: [mandateB], unit_count: 1, bank_last4: null, net: eur(73600), fees_settled: eur(0), status: 'excluded', exclusion_reason: 'no_payout_account' })]
        : [summaryItem({ status: 'pending', label: 'Reversement RV-2026-0001' })],
    counts: { transfers: 1, mandants: 1, units: 2 },
    totals: { net: eur(106800), fees_settled: status === 'draft' ? null : eur(9600) },
    funds: { month: '2026-11', collected: eur(120000), trust_account_last4: '9087', trust_bank: eur(500000), required: eur(450000), surplus: eur(50000) },
    controls: { bank_accounts: { ok: 1, total: 1 }, mandates: { in_force: 1, total: 1, to_renew: 0 }, funds: { covered: true } },
  },
});

export const summaryDraft = summary('draft', IDS.batchDraft);
export const summaryValidated = summary('validated', IDS.batchValidated);

const feeRow = (overrides: Record<string, unknown>) => ({
  mandant: mandantAwa,
  mandate: mandateA,
  unit_count: 2,
  term: { kind: 'percentage', basis_points: 700, flat_amount: null, base: 'rent', tax_mode: 'incl_tax', minimum: eur(0), payout_day: 5 },
  last_month_called: eur(140000),
  called: eur(140000),
  collected: eur(120000),
  fees_net: eur(8000),
  fees_tax: eur(1600),
  fees: eur(9600),
  fees_on_uncollected: eur(1600),
  uncollected_units: 1,
  source: 'estimate',
  scheduled_on: '2026-12-05',
  ...overrides,
});

export const feesOverview = {
  data: {
    from: '2026-11-01',
    to: '2026-11-30',
    currency: 'EUR',
    available: true,
    tax_rate_pcm: 20000,
    rows: [
      feeRow({}),
      feeRow({ mandant: mandantSci, mandate: mandateB, unit_count: 1, term: { kind: 'flat', basis_points: null, flat_amount: eur(5000), base: null, tax_mode: 'excl_tax', minimum: eur(0), payout_day: null }, last_month_called: eur(80000), called: eur(80000), collected: eur(80000), fees_net: eur(5000), fees_tax: eur(1000), fees: eur(6000), fees_on_uncollected: eur(0), uncollected_units: 0, source: 'statement', scheduled_on: null }),
    ],
    totals: { collected: eur(200000), fees: eur(15600), fees_net: eur(13000), fees_tax: eur(2600), fees_on_uncollected: eur(1600), mandants: 2, units: 3, uncollected_units: 1 },
    schedule: { kind: 'percentage', basis_points: 700, base: 'rent', tax_mode: 'incl_tax', matching: 1, total: 2 },
  },
};

const trustHead = {
  as_of: '2026-11-16',
  currency: 'EUR',
  kpis: {
    held: eur(450000),
    trust_bank: eur(500000),
    surplus: eur(50000),
    covered: true,
    deposits: { amount: eur(150000), lease_count: 1 },
    guarantee: { amount: eur(11000000), provider: 'Galian', used_basis_points: 409 },
    bank: { last4: '9087', bank_name: 'Crédit Agricole', reconciled_on: '2026-11-15', difference: eur(0) },
  },
  counts: { mandants: 2, leases: 1 },
};

export const trustByMandant = {
  data: {
    ...trustHead,
    group: 'mandant',
    rows: [
      { mandant: mandantAwa, payable: eur(120000), deposits: eur(150000), advances: eur(10000), total: eur(280000), last_movement_on: '2026-11-12' },
      { mandant: mandantSci, payable: eur(80000), deposits: eur(0), advances: eur(0), total: eur(80000), last_movement_on: null },
    ],
    totals: { payable: eur(200000), deposits: eur(150000), advances: eur(10000), total: eur(360000) },
  },
};

export const trustByLease = {
  data: {
    ...trustHead,
    group: 'lease',
    rows: [
      {
        lease: { id: OVERVIEW_IDS.lease, reference: 'BAIL-2026-0007' },
        units: [{ id: OVERVIEW_IDS.unit, reference: 'Apt 3B' }],
        tenants: [{ id: OVERVIEW_IDS.tenant, display_name: 'Karim Benali' }],
        mandant: mandantAwa,
        deposits: eur(150000),
        advances: eur(10000),
        total: eur(160000),
        last_movement_on: '2026-11-12',
      },
    ],
    totals: { deposits: eur(150000), advances: eur(10000), total: eur(160000) },
  },
};

const checklist = (overrides: Record<string, unknown>) => ({
  month: '2026-11',
  currency: 'EUR',
  closed: false,
  ended: true,
  closed_through: '2026-09-30',
  blockers: [] as string[],
  progress: { done: 4, total: 8 },
  steps: [
    { key: 'rents_called', done: true, facts: { installments: 12, upcoming: 0, amount: eur(840000) } },
    { key: 'fees_computed', done: true, facts: { fees: eur(15600) } },
    { key: 'collections_reconciled', done: false, facts: { unmatched_lines: 3, blockers: [] } },
    { key: 'arrears_followed', done: true, facts: { tenants_late: 2, leases_late: 2, leases_without_case: 0, recovery_cases: 2, formal_notices: 1 } },
    { key: 'reports_generated', done: false, facts: { to_generate: 2, draft: 1, generated: 3, published: 0 } },
    { key: 'payouts_prepared', done: false, facts: { to_prepare: 1, to_prepare_amount: eur(120000), scheduled_on: '2026-12-05', transfers: 0, transfers_amount: eur(0) } },
    { key: 'funds_checked', done: true, facts: { covered: true, surplus: eur(50000), reconciled_on: '2026-11-15' } },
    { key: 'period_locked', done: false, facts: { closed_through: '2026-09-30' } },
  ],
  ...overrides,
});

export const closingChecklist = { data: checklist({}) };
export const closingChecklistBlocked = { data: checklist({ blockers: ['trust_funds_gap', 'bank_reconciliation_missing'] }) };
export const closingChecklistRunning = { data: checklist({ ended: false }) };
