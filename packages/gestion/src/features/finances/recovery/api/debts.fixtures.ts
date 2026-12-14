// Formes de DebtRowShape, DebtListResource, DebtorAccountResource et ReminderBatchResource (module Recovery).

export const eur = (amount: number) => ({ amount, currency: 'EUR' });

export const DEBT_IDS = {
  louis: '01a26941-0001-7000-8000-000000000001',
  anais: '01a26941-0001-7000-8000-000000000002',
  louisLease: '01a26941-0002-7000-8000-000000000001',
  anaisLease: '01a26941-0002-7000-8000-000000000002',
  unit: '01a26941-0003-7000-8000-000000000001',
  property: '01a26941-0004-7000-8000-000000000001',
  mandant: '01a26941-0005-7000-8000-000000000001',
  installment: '01a26941-0006-7000-8000-000000000001',
  case: '01a26941-0007-7000-8000-000000000001',
  guarantor: '01a26941-0008-7000-8000-000000000001',
} as const;

const address = { line1: '5 rue Vendôme', line2: null, postal_code: '69006', city: 'Lyon', country: 'FR' };

export const louisRow = {
  party: { id: DEBT_IDS.louis, name: 'Louis Petit' },
  lease: { id: DEBT_IDS.louisLease, reference: 'BL-2026-0007' },
  unit: { id: DEBT_IDS.unit, reference: 'APT-7', address, property: { id: DEBT_IDS.property, name: 'Résidence Vendôme' } },
  mandant: { party_id: DEBT_IDS.mandant, name: 'Famille Bernard' },
  outstanding: eur(51000),
  items: 1,
  oldest_due_date: '2026-11-01',
  days_overdue: 15,
  has_account: true,
  reminders: { count: 2, last_on: '2026-11-08' },
  next_step: 'formal_notice',
  case: null,
};

export const anaisRow = {
  party: { id: DEBT_IDS.anais, name: 'Anaïs Roux' },
  lease: { id: DEBT_IDS.anaisLease, reference: 'BL-2026-0014' },
  unit: null,
  mandant: null,
  outstanding: eur(45000),
  items: 1,
  oldest_due_date: '2026-11-04',
  days_overdue: 12,
  has_account: false,
  reminders: { count: 0, last_on: null },
  next_step: 'first_reminder',
  case: null,
};

export const debtsBody = {
  data: [louisRow, anaisRow],
  meta: {
    as_of: '2026-11-16',
    page: 1,
    per_page: 25,
    total: 2,
    total_outstanding: eur(96000),
    tabs: { current: 2, plan: 0, procedure: 1, settled: 4 },
    summary: {
      total: eur(96000),
      debts: 2,
      tenants: 2,
      mandants: 1,
      buckets: [
        { bucket: '0_30', outstanding: eur(96000), items: 2, debts: 2 },
        { bucket: '31_90', outstanding: eur(0), items: 0, debts: 0 },
        { bucket: 'over_90', outstanding: eur(0), items: 0, debts: 0 },
      ],
      distribution: [
        { segment: 'lt_10', outstanding: eur(0), items: 0, debts: 0 },
        { segment: '10_19', outstanding: eur(96000), items: 2, debts: 2 },
        { segment: '20_30', outstanding: eur(0), items: 0, debts: 0 },
        { segment: 'over_30', outstanding: eur(0), items: 0, debts: 0 },
      ],
      unassigned: { items: 0, outstanding: eur(0) },
    },
    choices: {
      mandants: [{ party_id: DEBT_IDS.mandant, name: 'Famille Bernard' }],
      properties: [{ id: DEBT_IDS.property, name: 'Résidence Vendôme' }],
    },
  },
};

export const debtsEmpty = {
  data: [],
  meta: {
    ...debtsBody.meta,
    total: 0,
    total_outstanding: eur(0),
    tabs: { current: 0, plan: 0, procedure: 0, settled: 0 },
    summary: {
      ...debtsBody.meta.summary,
      total: eur(0),
      debts: 0,
      tenants: 0,
      mandants: 0,
      buckets: debtsBody.meta.summary.buckets.map((bucket) => ({ ...bucket, outstanding: eur(0), items: 0, debts: 0 })),
      distribution: debtsBody.meta.summary.distribution.map((segment) => ({ ...segment, outstanding: eur(0), items: 0, debts: 0 })),
    },
    choices: { mandants: [], properties: [] },
  },
};

export const louisLeaseBody = {
  ...louisRow,
  receivables: [
    {
      type: 'installment',
      item_id: DEBT_IDS.installment,
      reference: null,
      period: { start: '2026-11-01', end: '2026-11-30' },
      issued_on: '2026-10-25',
      due_date: '2026-11-01',
      days_overdue: 15,
      total: eur(51000),
      outstanding: eur(51000),
      rent: eur(46000),
      charges: eur(5000),
    },
  ],
  rent: { rent: eur(46000), charges: eur(5000) },
  last_payment: { amount: eur(51000), received_on: '2026-10-02', method: 'transfer' },
  next_installment: { due_date: '2026-12-01', amount: eur(51000) },
  on_time: { on_time: 7, total: 8 },
  deposit_held: eur(46000),
  guarantors: [{ party_id: DEBT_IDS.guarantor, name: 'Michel Petit', ends_on: null }],
  insured_until: '2027-03-31',
  timeline: [
    { kind: 'due', date: '2026-11-01', type: 'installment', amount: eur(51000), note: null, reference: null, author: null },
    { kind: 'reminder', date: '2026-11-05', type: 'reminder', amount: null, note: null, reference: null, author: 'Sophie Delmas' },
    { kind: 'reminder', date: '2026-11-08', type: 'reminder', amount: null, note: null, reference: null, author: 'Sophie Delmas' },
  ],
};

export const accountBody = {
  data: {
    party: { id: DEBT_IDS.louis, name: 'Louis Petit' },
    has_account: true,
    tenant_since: '2026-04-01',
    balance_due: eur(51000),
    oldest_due_date: '2026-11-01',
    days_overdue: 15,
    last_payment: louisLeaseBody.last_payment,
    next_installment: louisLeaseBody.next_installment,
    on_time: { on_time: 7, total: 8 },
    leases: [louisLeaseBody],
  },
};

export const reminderBody = (statuses: readonly ('queued' | 'already_reminded' | 'no_account' | 'nothing_due')[]) => {
  const targets = [
    [DEBT_IDS.louisLease, DEBT_IDS.louis],
    [DEBT_IDS.anaisLease, DEBT_IDS.anais],
  ] as const;
  const count = (status: string) => statuses.filter((item) => item === status).length;
  return {
    data: statuses.map((status, index) => ({
      lease_id: targets[index]?.[0],
      party_id: targets[index]?.[1],
      status,
      reminded_on: status === 'queued' ? '2026-11-16' : null,
      case_id: null,
    })),
    meta: { queued: count('queued'), already_reminded: count('already_reminded'), no_account: count('no_account'), nothing_due: count('nothing_due') },
  };
};
