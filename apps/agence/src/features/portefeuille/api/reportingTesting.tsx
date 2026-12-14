import { OrganizationGate } from "@eguardimmo/shell";
import { ToastProvider, TooltipProvider } from "@eguardimmo/ui";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactElement } from "react";
import { vi } from "vitest";
import { PortefeuilleSourceProvider } from "../source";
import { createApiPortefeuilleSource } from "./apiPortefeuille";
import { createApiMandatesSource } from "./mandatesSource";
import { ID, ORG, mandantRow, mandateDetail, mandateSummary, mockApi, orgPath, page } from "./testing";
import type { MockRoute } from "./testing";

type Json = Record<string, unknown>;

export const NOW = new Date("2026-11-15T09:00:00Z");
export const LEASE_ID = "01934f6e-0000-7000-8000-000000000401";
export const TENANT_ID = "01934f6e-0000-7000-8000-000000000402";
export const BATCH_ID = "01934f6e-0000-7000-8000-000000000403";
export const PAYOUT_ID = "01934f6e-0000-7000-8000-000000000404";

export const euros = (amount: number): Json => ({ amount, currency: "EUR" });

export const reportingMandant = (overrides: Json = {}): Json => ({
  id: ID.mandant,
  display_name: "Claire Vasseur",
  type: "individual",
  legal_form: null,
  email: "claire.vasseur@example.com",
  is_archived: false,
  ...overrides,
});

export const reportingUnit = (overrides: Json = {}): Json => ({
  id: ID.unitA,
  reference: "A12",
  property: { id: ID.property, name: "Résidence du Port" },
  address: { line1: "4 quai du Port", line2: null, postal_code: "69002", city: "Lyon", country: "FR" },
  unit_type: { key: "apartment", semantic_key: "residential" },
  surface_hundredths: 4_500,
  ...overrides,
});

export const reportingDebt = (overrides: Json = {}): Json => ({ amount: euros(65_000), oldest_due_date: "2026-11-05", days_late: 10, installments: 1, ...overrides });

export const reportingLetting = (overrides: Json = {}): Json => ({
  unit: reportingUnit(),
  lease: { id: LEASE_ID, reference: "B-2026-0001" },
  tenants: [{ id: TENANT_ID, display_name: "Julien Morel" }],
  rent_total: euros(85_000),
  state: "debt",
  debt: reportingDebt(),
  ...overrides,
});

export const reportingPayout = (overrides: Json = {}): Json => ({
  id: PAYOUT_ID,
  batch: { id: BATCH_ID, number: "VIR-2026-010" },
  status: "paid",
  execution_on: "2026-11-05",
  executed_on: "2026-11-05",
  net: euros(78_000),
  fees_settled: euros(7_000),
  bank_last4: "0189",
  ...overrides,
});

export const reportingDocument = (overrides: Json = {}): Json => ({
  kind: "signed_mandate",
  name: "mandat-signe.pdf",
  date: "2025-12-20",
  mandate_id: ID.mandate,
  file_id: ID.signedFile,
  report_id: null,
  is_shared: false,
  ...overrides,
});

const fee = { kind: "percentage", basis_points: 700, flat_amount: null, base: "rent_and_charges", tax_mode: "excl_tax" };
const meta = (total: number): Json => ({ page: 1, per_page: 25, total, last_page: 1, as_of: "2026-11-15" });

export const mandantListJson = (overrides: Json = {}): Json => ({
  data: [
    {
      mandant: reportingMandant(),
      state: "active",
      mandate: { id: ID.mandate, reference: "M-2026-0001", end_date: "2028-12-31" },
      running_mandate_count: 1,
      unit_count: 1,
      monthly_rent: euros(85_000),
      payable: euros(78_000),
      debt: euros(65_000),
      iban_last4: "0189",
    },
  ],
  meta: meta(1),
  counts: { all: 1, active: 1, renewal: 0, no_iban: 0, archived: 0 },
  kpis: {
    mandants: { total: 1, by_type: { individual: 1, civil_company: 0, joint_ownership: 0, company: 0 } },
    monthly_rent: { amount: euros(85_000), unit_count: 1 },
    payable: { amount: euros(78_000), next_payout_on: "2026-12-05" },
    renewals: { count: 0, before: null },
  },
  facets: { cities: ["Lyon"], types: ["individual"] },
  ...overrides,
});

export const mandantOverviewJson = (overrides: Json = {}): Json => ({
  data: {
    mandant: {
      ...reportingMandant(),
      phone: "+33612345678",
      address: { line1: "18 rue de la Paix", line2: null, postal_code: "69002", city: "Lyon", country: "FR" },
      since: "2025-12-20",
      iban_last4: "0189",
    },
    counts: { units: 1, mandates: 1, payouts: 1, documents: 1 },
    month: { month: "2026-11", called: euros(85_000), collected: euros(20_000), fees_estimate: { net: euros(5_950), tax: euros(1_190), total: euros(7_140), minimum_applied: false } },
    payable: { amount: euros(78_000), in_transit: euros(0), next_payout_on: "2026-12-05" },
    overdue: {
      total: euros(65_000),
      items: [{ unit: reportingUnit(), lease: { id: LEASE_ID, reference: "B-2026-0001" }, tenants: [{ id: TENANT_ID, display_name: "Julien Morel" }], ...reportingDebt() }],
    },
    units: [{ ...reportingLetting(), mandate: { id: ID.mandate, reference: "M-2026-0001" }, collected: euros(20_000) }],
    mandates: [{ id: ID.mandate, reference: "M-2026-0001", state: "active", start_date: "2026-01-01", end_date: "2028-12-31", unit_count: 1, fee, payout_day: 5 }],
    payouts: [reportingPayout()],
    documents: [reportingDocument()],
    ...overrides,
  },
});

export const mandateListJson = (overrides: Json = {}): Json => ({
  data: [
    {
      id: ID.mandate,
      reference: "M-2026-0001",
      status: "active",
      state: "active",
      mandant: reportingMandant(),
      unit_count: 1,
      monthly_rent: euros(85_000),
      fee,
      payout_day: 5,
      start_date: "2026-01-01",
      end_date: "2028-12-31",
      tacit_renewal: false,
      is_archived: false,
    },
  ],
  meta: meta(1),
  counts: { all: 1, active: 1, renewal: 0, ended: 0, draft: 0 },
  kpis: { active: { count: 1, unit_count: 1 }, fee: { uniform: true, value: fee }, renewals: { count: 0, items: [] } },
  facets: { cities: ["Lyon"], mandants: [{ id: ID.mandant, label: "Claire Vasseur" }] },
  ...overrides,
});

export const mandateOverviewJson = (overrides: Json = {}): Json => ({
  data: {
    mandate: { id: ID.mandate, reference: "M-2026-0001", state: "active", start_date: "2026-01-01", end_date: "2028-12-31", months_remaining: 25, unit_count: 1, monthly_rent: euros(85_000) },
    mandant: { ...reportingMandant(), iban_last4: "0189", payable: { amount: euros(78_000), next_payout_on: "2026-12-05" } },
    agency: { legal_name: "Agence Soleil SAS", guarantee_provider: "Galian", professional_card_number: "CPI 6901 2026" },
    units: [reportingLetting()],
    counts: { units: 1, payouts: 1, documents: 1, history: 2 },
    documents: [reportingDocument()],
    payouts: [reportingPayout()],
    history: [
      { type: "payout_executed", date: "2026-11-05", unit_id: null, amount: euros(78_000), batch_number: "VIR-2026-010" },
      { type: "signed", date: "2025-12-20", unit_id: null, amount: null, batch_number: null },
    ],
    ...overrides,
  },
});

export const terminationPreviewJson = (overrides: Json = {}): Json => ({
  data: {
    mandate: { id: ID.mandate, reference: "M-2026-0001", end_date: "2028-12-31" },
    notice_months: 3,
    notice_given_on: "2026-11-15",
    earliest_effective_on: "2027-02-14",
    effective_on: "2027-02-14",
    fees_due_until: "2027-02-14",
    final_payout_on: "2027-03-05",
    leases: [{ id: LEASE_ID, reference: "B-2026-0001", units: [reportingUnit()], tenants: [{ id: TENANT_ID, display_name: "Julien Morel" }], overdue: euros(65_000), deposit_held: euros(80_000) }],
    totals: { lease_count: 1, overdue: euros(65_000), deposits_held: euros(80_000) },
    payable: euros(78_000),
    pending_payouts: [],
    ...overrides,
  },
});

export function renderConnected(ui: ReactElement, routes: Record<string, MockRoute> = {}, role: "owner" | "accountant" = "owner") {
  const mandate = orgPath(`/mandates/${ID.mandate}`);
  const api = mockApi({
    "GET /sanctum/csrf-cookie": { status: 204 },
    "GET /api/v1/me/profiles": { body: { data: [{ space: "organization", label: "Agence Soleil", meta: { organization: ORG, kind: "agency", role } }] } },
    [`GET ${orgPath("/mandates")}`]: (call) => ({ body: page(call.search.get("archived") === "1" ? [] : [mandateSummary()]) }),
    [`GET ${orgPath("/mandates/mandants")}`]: { body: { data: [mandantRow()] } },
    [`GET ${mandate}`]: { body: { data: mandateDetail() } },
    [`GET ${mandate}/end-request`]: { body: { data: null } },
    [`GET ${mandate}/documents`]: { body: { data: [] } },
    [`GET ${orgPath("/reporting/mandants")}`]: { body: mandantListJson() },
    [`GET ${orgPath(`/reporting/mandants/${ID.mandant}`)}`]: { body: mandantOverviewJson() },
    [`GET ${orgPath("/reporting/mandates")}`]: { body: mandateListJson() },
    [`GET ${orgPath(`/reporting/mandates/${ID.mandate}`)}`]: { body: mandateOverviewJson() },
    [`GET ${orgPath(`/reporting/mandates/${ID.mandate}/termination-preview`)}`]: { body: terminationPreviewJson() },
    ...routes,
  });
  vi.stubGlobal("fetch", api.fetchImpl);
  const source = createApiPortefeuilleSource({ mandates: createApiMandatesSource({ client: api.client, organizationId: ORG }), agencyName: "Agence Soleil", canWrite: role === "owner", now: () => NOW });
  const client = new QueryClient({ defaultOptions: { queries: { retry: false, retryDelay: 0 }, mutations: { retry: false } } });
  const user = userEvent.setup();
  const view = render(
    <QueryClientProvider client={client}>
      <TooltipProvider>
        <ToastProvider>
          <OrganizationGate apiUrl="https://api.test" authUrl="https://auth.test" kind="agency">
            <PortefeuilleSourceProvider value={source}>{ui}</PortefeuilleSourceProvider>
          </OrganizationGate>
        </ToastProvider>
      </TooltipProvider>
    </QueryClientProvider>,
  );
  return { ...api, ...view, user };
}
