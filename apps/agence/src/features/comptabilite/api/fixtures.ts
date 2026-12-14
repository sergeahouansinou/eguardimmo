export const IDS = {
  tenant: "01934f6e-0000-7000-8000-000000000a01",
  owner: "01934f6e-0000-7000-8000-000000000a02",
  bank: "01934f6e-0000-7000-8000-000000000a03",
  roux: "01934f6e-0000-7000-8000-000000000b01",
  petit: "01934f6e-0000-7000-8000-000000000b02",
  lease: "01934f6e-0000-7000-8000-000000000c01",
  unit: "01934f6e-0000-7000-8000-000000000c02",
  entry: "01934f6e-0000-7000-8000-000000000d01",
  call: "01934f6e-0000-7000-8000-000000000e01",
  payment: "01934f6e-0000-7000-8000-000000000e02",
  other: "01934f6e-0000-7000-8000-000000000e03",
  match: "01934f6e-0000-7000-8000-000000000f01",
} as const;

export const eur = (amount: number) => ({ amount, currency: "EUR" });

const account = { id: IDS.tenant, code: "2000", label: "Créances locataires", role: "tenant_receivable" };
const roux = { id: IDS.roux, name: "Anaïs Roux" };

export function line(id: string, reference: string, label: string, debit: number, credit: number, extra: Record<string, unknown> = {}) {
  return {
    id,
    entry_id: IDS.entry,
    reference,
    position: 1,
    date: "2026-11-01",
    journal: debit > 0 ? "rent" : "bank",
    label,
    account,
    party: roux,
    lease_id: IDS.lease,
    unit_id: IDS.unit,
    debit: eur(debit),
    credit: eur(credit),
    balance: eur(debit - credit),
    match: null as { id: string; code: string } | null,
    is_reversal: false,
    ...extra,
  };
}

export const callLine = line(IDS.call, "2026-000002", "Loyer novembre", 45000, 0);
export const paymentLine = line(IDS.payment, "2026-000003", "Encaissement", 0, 45000, { balance: eur(0) });
export const otherLine = line(IDS.other, "2026-000004", "Charges", 90000, 0, { balance: eur(90000) });

export function linesPage(lines: readonly ReturnType<typeof line>[], meta: Record<string, unknown> = {}) {
  return {
    data: {
      lines,
      groups: [
        { party: roux, lines: lines.length, debit: eur(135000), credit: eur(45000), opening_balance: eur(5000), closing_balance: eur(95000), lease_ids: [IDS.lease], unit_ids: [IDS.unit] },
      ],
    },
    meta: {
      page: 1,
      per_page: 25,
      total: lines.length,
      debit: eur(135000),
      credit: eur(45000),
      journals: { rent: 2, bank: 1, fees: 1, deposits: 2, recovery: 0, adjustments: 0, purchases: 4 },
      ...meta,
    },
  };
}

export const balances = {
  data: [
    { ...account, normal_side: "debit", balances: [eur(126000)] },
    { id: IDS.owner, code: "3000", label: "Dettes mandants", role: "owner_payable", normal_side: "credit", balances: [eur(1110400)] },
    { id: IDS.bank, code: "1010", label: "Banque, compte de tiers", role: "trust_bank", normal_side: "debit", balances: [eur(2431840)] },
  ],
};

export const trialBalances = {
  data: balances.data.map((item) => ({ ...item, movements: [{ opening_balance: eur(10000), debit: eur(30000), credit: eur(20000), closing_balance: eur(20000) }] })),
};

export const summary = {
  data: {
    as_of: "2026-11-13",
    tenant_debts: { amount: eur(126000), debtor_accounts: 3 },
    owner_payable: eur(1110400),
    trust_bank: eur(2431840),
    bank: eur(100),
    unmatched: { count: 9, since: "2026-09-01" },
  },
};

export const parties = {
  data: [{ party: roux, balance: eur(45000), lines: 3 }],
  meta: { page: 1, per_page: 100, total: 1, balance: eur(45000) },
};

export const leases = {
  data: [{ id: IDS.lease, reference: "B-2025-009", currency: "EUR", main_unit: { reference: "Studio 4" }, tenants: [{ display_name: "Anaïs Roux" }] }],
  meta: { next_cursor: null },
};

export const movements = {
  data: {
    opening_balance: eur(5000),
    debit: eur(135000),
    credit: eur(45000),
    closing_balance: eur(95000),
    summary: { as_of: "2026-11-13", balance: eur(95000), called: eur(200000), paid: eur(150000), deposit_held: eur(70000), last_payment_on: "2026-11-02" },
    lines: [callLine, paymentLine],
  },
  meta: { page: 1, per_page: 25, total: 2, debit: eur(135000), credit: eur(45000) },
};

export const payouts = { data: { month: "2026-11", kpis: { to_pay: { payable: eur(1000), mandants: 1, scheduled_on: "2026-11-15" }, last_run: null } } };

export const overview = { data: { account: { id: IDS.bank, label: "Compte mandants", bank_name: "CIC", last4: "4521", ledger_role: "trust_bank", currency: "EUR" }, last_reconciled_on: "2026-11-10" } };
