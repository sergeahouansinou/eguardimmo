export const IDS = {
  installment: "01934f6e-0000-7000-8000-000000000201",
  installmentPaid: "01934f6e-0000-7000-8000-000000000202",
  lease: "01934f6e-0000-7000-8000-000000000203",
  tenant: "01934f6e-0000-7000-8000-000000000204",
  mandant: "01934f6e-0000-7000-8000-000000000205",
  unit: "01934f6e-0000-7000-8000-000000000206",
  property: "01934f6e-0000-7000-8000-000000000207",
  receipt: "01934f6e-0000-7000-8000-000000000208",
  invoice: "01934f6e-0000-7000-8000-000000000209",
  draft: "01934f6e-0000-7000-8000-00000000020a",
  payment: "01934f6e-0000-7000-8000-00000000020b",
  cheque: "01934f6e-0000-7000-8000-00000000020c",
  online: "01934f6e-0000-7000-8000-00000000020d",
  onlineFailed: "01934f6e-0000-7000-8000-00000000020e",
};

export const eur = (amount: number) => ({ amount, currency: "EUR" });

const windowMeta = (total: number) => ({ page: 1, per_page: 25, total, last_page: 1, as_of: "2026-11-13" });
const unit = { id: IDS.unit, reference: "Studio 4", property_id: IDS.property, property_name: "Résidence Vendôme" };
const tenant = { id: IDS.tenant, name: "Anaïs Roux" };
const mandant = { id: IDS.mandant, name: "Marc Chevalier" };
const lease = { id: IDS.lease, reference: "BL-2026-42865" };
const november = { start: "2026-11-01", end: "2026-11-30" };

const rentRow = (overrides: Record<string, unknown> = {}) => ({
  id: IDS.installment,
  lease,
  unit: { ...unit, address: { line1: "5 rue Vendôme", postal_code: "69006", city: "Lyon", country: "FR" } },
  tenant,
  mandant,
  letting_kind: "furnished",
  period: november,
  due_date: "2026-11-05",
  status: "issued",
  is_overdue: true,
  amounts: { total: eur(45000), collected: eur(0), outstanding: eur(45000) },
  notice: { number: "AV-2026-0012", issued_on: "2026-10-25" },
  receipt: null,
  receipt_state: "not_due",
  ...overrides,
});

export const rentOverview = {
  data: [
    rentRow(),
    rentRow({
      id: IDS.installmentPaid,
      unit: { ...unit, reference: "Apt 12", address: { line1: "14 rue de la République", city: "Lyon" } },
      tenant: { id: IDS.tenant, name: "Thomas Girard" },
      status: "paid",
      is_overdue: false,
      amounts: { total: eur(70000), collected: eur(70000), outstanding: eur(0) },
      receipt: { id: IDS.receipt, number: "Q-2026-0031", issued_on: "2026-11-03" },
      receipt_state: "issued",
    }),
  ],
  meta: {
    ...windowMeta(2),
    month: "2026-11",
    tabs: { all: 2, unpaid: 1, receipts_pending: 0 },
    kpis: {
      called: { amount: eur(115000), count: 2 },
      collected: { amount: eur(70000), rate_percent: 61 },
      outstanding: { amount: eur(45000), count: 1 },
      receipts: { issued: 1, awaiting_payment: 1 },
    },
    totals: { called: eur(115000), collected: eur(70000), outstanding: eur(45000) },
    choices: { mandants: [{ id: IDS.mandant, label: "Marc Chevalier" }], properties: [{ id: IDS.property, label: "Résidence Vendôme" }], letting_kinds: ["furnished", "unfurnished"] },
    due_to_call: 3,
  },
};

const invoiceRow = (overrides: Record<string, unknown> = {}) => ({
  id: IDS.invoice,
  kind: "invoice",
  number: "F-2026-0148",
  recipient: { id: IDS.mandant, name: "Marc Chevalier", is_mandant: true },
  subject: "Honoraires de gestion, novembre",
  issued_on: "2026-11-13",
  due_on: "2026-12-13",
  total_net: eur(7950),
  total_gross: eur(9540),
  outstanding: eur(9540),
  status: "issued",
  state: "sent",
  sent_at: "2026-11-13T09:00:00+00:00",
  lock_version: 1,
  ...overrides,
});

export const invoiceOverview = {
  data: [invoiceRow(), invoiceRow({ id: IDS.draft, number: null, subject: "Honoraires de location", issued_on: null, due_on: null, outstanding: null, status: "draft", state: "draft", sent_at: null, lock_version: 0 })],
  meta: {
    ...windowMeta(2),
    tabs: { all: 2, draft: 1, sent: 1, overdue: 0, paid: 0 },
    kpis: {
      invoiced: { month: "2026-11", amount: eur(9540), count: 1 },
      receivable: { amount: eur(9540), count: 1 },
      overdue: { amount: eur(0), count: 0 },
      drafts: { amount: eur(9540), count: 1 },
    },
    totals: { total_net: eur(15900), total_gross: eur(19080) },
    choices: { recipients: [{ id: IDS.mandant, label: "Marc Chevalier" }] },
  },
};

const collectionRow = (overrides: Record<string, unknown> = {}) => ({
  id: IDS.payment,
  received_on: "2026-11-10",
  tenant: { id: IDS.tenant, name: "Olivier Blanc" },
  lease,
  unit: { ...unit, reference: "Lot 4", property_name: "17 avenue des Acacias" },
  mandant: { id: IDS.mandant, name: "SCI Les Acacias" },
  method: "transfer",
  online: false,
  reference: "VIR 10/11 BLANC",
  amount: eur(122000),
  fees: { amount: eur(8540), estimated: true },
  state: "matched",
  cancelled_on: null,
  cancellation_reason: null,
  allocations: [{ installment_id: IDS.installment, period: november, amount: eur(122000) }],
  advance: eur(0),
  ...overrides,
});

export const collections = {
  data: [collectionRow(), collectionRow({ id: IDS.cheque, received_on: "2026-11-06", tenant: { id: IDS.tenant, name: "Inès Laurent" }, method: "cheque", reference: null, amount: eur(74000), fees: null, state: "unmatched" })],
  meta: {
    ...windowMeta(2),
    period: { from: "2026-11-01", to: "2026-11-30" },
    tabs: { received: 2, to_reconcile: 1, rejected: 0 },
    kpis: {
      collected: { amount: eur(196000), count: 2 },
      called: { month: "2026-11", amount: eur(241000), collected: eur(196000), rate_percent: 81 },
      remaining: { month: "2026-11", amount: eur(45000), tenants: 1 },
      fees: { amount: eur(13720), source: "estimate" },
      to_reconcile: { count: 1, first: { id: IDS.cheque, tenant: "Inès Laurent", method: "cheque" } },
    },
    totals: { amount: eur(196000), fees: null },
    comparison: null,
    choices: { mandants: [{ id: IDS.mandant, label: "SCI Les Acacias" }], properties: [{ id: IDS.property, label: "17 avenue des Acacias" }], methods: ["transfer", "cheque", "cash", "direct_debit", "card"] },
  },
};

export const preview = (amount: number) => ({
  data: {
    lease,
    tenant,
    unit,
    mandant,
    open_installments: [{ id: IDS.installment, due_date: "2026-11-05", period: november, outstanding: eur(45000) }],
    due_total: eur(45000),
    default_amount: eur(45000),
    amount: eur(amount),
    allocations: [{ installment_id: IDS.installment, amount: eur(Math.min(amount, 45000)) }],
    advance: eur(Math.max(0, amount - 45000)),
    remaining_due: eur(Math.max(0, 45000 - amount)),
    fees: { amount: eur(3150), estimated: true },
    owner_share: eur(Math.min(amount, 45000) - 3150),
  },
});

const onlineRow = (overrides: Record<string, unknown> = {}) => ({
  id: IDS.online,
  created_at: "2026-11-12T08:30:00+00:00",
  confirmed_at: "2026-11-12T08:31:00+00:00",
  lease,
  tenant: { id: IDS.tenant, name: "Inès Laurent" },
  unit: { ...unit, reference: "Apt 5" },
  method: "card",
  amount: eur(74000),
  fees: { total: eur(1073), provider: eur(963), application: eur(110) },
  net: eur(72927),
  status: "succeeded",
  state: "paid",
  failure_code: null,
  ...overrides,
});

export const onlineOverview = {
  data: [onlineRow(), onlineRow({ id: IDS.onlineFailed, confirmed_at: null, tenant, unit, amount: eur(45000), fees: null, net: null, status: "failed", state: "failed", failure_code: "card_declined" })],
  meta: {
    ...windowMeta(2),
    tabs: { all: 2, paid: 1, processing: 0, failed: 1 },
    kpis: {
      paid: { month: "2026-11", amount: eur(74000), count: 1 },
      processing: { amount: eur(0), count: 0 },
      failed: { month: "2026-11", count: 1, latest: { id: IDS.onlineFailed, tenant: "Anaïs Roux", method: "card", failure_code: "card_declined" } },
      fees: { month: "2026-11", amount: eur(1073), pending_count: 0 },
    },
    choices: { properties: [{ id: IDS.property, label: "Résidence Vendôme" }] },
  },
};
