import { ToastProvider, TooltipProvider } from "@eguardimmo/ui";
import { useShellSource } from "@eguardimmo/shell";
import { render, screen, waitFor } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { BiensRoot } from "@/features/gestion/BiensRoot";
import { BauxScreen, LocatairesScreen } from "@/features/gestion/screens";
import { AgencyPortfolioScreen, AgencyUnitFiche, AgencyUnitSummary, LotsScreen } from "@eguardimmo/gestion/biens";
import { Providers } from "./providers";

const ORG = "01934f6e-0000-7000-8000-00000000000b";

const state = vi.hoisted((): { mode: "demo" | "api" } => ({ mode: "api" }));

vi.mock("@/lib/env", () => ({
  get dataSource() {
    return state.mode;
  },
  apiEnv: () => ({ NEXT_PUBLIC_API_URL: "https://api.test", NEXT_PUBLIC_AUTH_URL: "https://auth.test", NEXT_PUBLIC_DATA_SOURCE: state.mode }),
}));

vi.mock("next/link", () => ({
  default: ({ href, children, ...props }: { href: string; children?: React.ReactNode }) => (
    <a href={href} {...props}>
      {children}
    </a>
  ),
}));

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn(), back: vi.fn(), prefetch: vi.fn() }),
  useSearchParams: () => new URLSearchParams(),
  usePathname: () => "/biens",
}));

interface Reply {
  status?: number;
  body: unknown;
}

function stubApi(routes: Record<string, Reply>) {
  const calls: string[] = [];
  const fetchMock = vi.fn<typeof fetch>((input) => {
    const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.toString() : input.url);
    calls.push(url.pathname);
    const reply = routes[url.pathname] ?? { status: 500, body: { type: "about:blank", title: "Route non prévue", status: 500, code: "server_error" } };
    return Promise.resolve(new Response(JSON.stringify(reply.body), { status: reply.status ?? 200, headers: { "Content-Type": "application/json" } }));
  });
  vi.stubGlobal("fetch", fetchMock);
  return calls;
}

const profiles: Reply = {
  body: { data: [{ space: "organization", label: "Agence Soleil", meta: { organization: ORG, kind: "agency", role: "owner" } }] },
};

const emptyPage: Reply = { body: { data: [], meta: { per_page: 50, next_cursor: null } } };

const UNIT = "01934f6e-0000-7000-8000-0000000000a1";
const money = (amount: number) => ({ amount, currency: "EUR" });

const emptyLeases: Reply = {
  body: {
    data: [],
    meta: { page: 1, per_page: 25, total: 0, last_page: 1, as_of: "2026-11-17" },
    counts: { running: 0, late: 0, notice: 0, to_revise: 0, ended: 0, upcoming: 0, draft: 0, archived: 0, all: 0 },
    kpis: {
      running: { total: 0, furnished: 0, unfurnished: 0, other: 0 },
      revisions: { count: 0, within_days: 60, leases: [] },
      ending: { count: 0, within_months: 6, leases: [] },
      debt: { count: 0, amount: money(0) },
    },
    facets: { mandants: [], properties: [], tenants: [] },
  },
};

const emptyPortfolio: Reply = {
  body: {
    data: [],
    meta: { page: 1, per_page: 25, total: 0, last_page: 1, as_of: "2026-11-17" },
    counts: { all: 0, debt: 0, notice: 0, vacant: 0, mandate_renewal: 0 },
    kpis: {
      units: { total: 0, rented: 0, vacant: 0, under_mandate: 0, mandants: 0 },
      month: { month: "2026-11", currency: "EUR", rent_called: money(0), rent_collected: money(0), collection_rate_basis_points: null },
      debt: { amount: money(0), units: 0 },
    },
    facets: { cities: [], unit_types: [], properties: [], mandants: [], tenants: [] },
  },
};

const leasedUnit: Reply = {
  body: {
    data: {
      unit: {
        id: UNIT,
        reference: "Lot 7",
        property: { id: "01934f6e-0000-7000-8000-0000000000b1", name: "Résidence Test" },
        address: { line1: "1 rue Neuve", postal_code: "69002", city: "Lyon", country: "FR" },
        unit_type: { id: "01934f6e-0000-7000-8000-0000000000c1", key: "apartment", label: "Appartement", semantic_key: "residential" },
        surface_hundredths: 3800,
        floor: 1,
        characteristics: {},
        cover_photo_id: null,
        photo_count: 0,
        is_archived: false,
      },
      occupancy: "rented",
      state: "up_to_date",
      lease: { id: "01934f6e-0000-7000-8000-0000000000d1", reference: "B-1", letting: "unfurnished", is_main_unit: true, start_date: "2024-09-01", end_date: null, departure_on: null },
      tenants: [],
      mandate: null,
      rent: { rent: money(64000), charges: money(6000), vat: money(0), total: money(70000), deposit: null },
      debt: null,
      month: { month: "2026-11", collected: money(0), last_payment_on: null },
      deposit_held: money(0),
      counts: { payments: 0, documents: 0, interventions: 0 },
    },
  },
};

function Probe() {
  return <p>{typeof useShellSource().shell}</p>;
}

function renderWith(children: React.ReactNode) {
  return render(
    <Providers>
      <TooltipProvider>
        <ToastProvider>{children}</ToastProvider>
      </TooltipProvider>
    </Providers>,
  );
}

beforeEach(() => {
  state.mode = "api";
});

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("fournisseurs de l'application selon la source de données", () => {
  it("fournit la coquille de démonstration en mode démo, sans appeler l'API", () => {
    state.mode = "demo";
    const calls = stubApi({});

    renderWith(<Probe />);

    expect(screen.getByText("function")).toBeTruthy();
    expect(calls).toEqual([]);
  });

  it("fournit la coquille du serveur en mode api, après l'ouverture de l'agence", async () => {
    const calls = stubApi({ "/api/v1/me/profiles": profiles });

    renderWith(<Probe />);

    expect(await screen.findByText("function")).toBeTruthy();
    expect(calls).toEqual(["/api/v1/me/profiles"]);
  });

  it("monte la source API des baux sous l'agence", async () => {
    const calls = stubApi({ "/api/v1/me/profiles": profiles, [`/api/v1/org/${ORG}/reporting/leases`]: emptyLeases });

    renderWith(<BauxScreen />);

    expect(await screen.findByText("Aucun bail")).toBeTruthy();
    expect(screen.queryByRole("table", { name: "Baux" })).toBeNull();
    expect(calls).toContain(`/api/v1/org/${ORG}/reporting/leases`);
  });

  it("monte la source API des locataires sous l'agence", async () => {
    const calls = stubApi({ "/api/v1/me/profiles": profiles });

    renderWith(<LocatairesScreen />);

    await waitFor(() => { expect(calls).toContain(`/api/v1/org/${ORG}/reporting/tenants`); });
  });

  it("monte la source API des biens sous l'agence", async () => {
    const calls = stubApi({ "/api/v1/me/profiles": profiles, [`/api/v1/org/${ORG}/units`]: emptyPage, [`/api/v1/org/${ORG}/properties`]: emptyPage });

    renderWith(
      <BiensRoot>
        <LotsScreen />
      </BiensRoot>,
    );

    await waitFor(() => { expect(calls).toContain(`/api/v1/org/${ORG}/units`); });
    expect(document.body.textContent).not.toContain("Apt 12");
  });

  it("monte le parc de l'agence sur sa lecture dédiée", async () => {
    const calls = stubApi({ "/api/v1/me/profiles": profiles, [`/api/v1/org/${ORG}/reporting/portfolio`]: emptyPortfolio });

    renderWith(
      <BiensRoot>
        <AgencyPortfolioScreen />
      </BiensRoot>,
    );

    expect(await screen.findByText("Aucun bien pour le moment")).toBeTruthy();
    expect(calls).toContain(`/api/v1/org/${ORG}/reporting/portfolio`);
  });

  it("branche toutes les sources de la fiche d'un bien de l'agence", async () => {
    const calls = stubApi({ "/api/v1/me/profiles": profiles, [`/api/v1/org/${ORG}/reporting/portfolio/${UNIT}`]: leasedUnit });

    renderWith(
      <BiensRoot>
        <AgencyUnitFiche id={UNIT}>
          <AgencyUnitSummary id={UNIT} />
        </AgencyUnitFiche>
      </BiensRoot>,
    );

    expect(await screen.findByRole("heading", { level: 1, name: /Lot 7/ })).toBeTruthy();
    await waitFor(() => {
      for (const path of ["/rent/payments", "/interventions", "/documents/certificates", "/properties/01934f6e-0000-7000-8000-0000000000b1/contacts", `/units/${UNIT}/photos`]) {
        expect(calls).toContain(`/api/v1/org/${ORG}${path}`);
      }
    });
  });

  it("ne monte aucune source de démonstration des biens en mode api sans session", () => {
    state.mode = "api";
    vi.spyOn(console, "error").mockImplementation(() => undefined);

    expect(() => render(<BiensRoot><LotsScreen /></BiensRoot>)).toThrow();
  });

  it("n'enveloppe pas les biens de démonstration en mode démo", () => {
    state.mode = "demo";

    render(
      <BiensRoot>
        <p>Écran de démonstration</p>
      </BiensRoot>,
    );

    expect(screen.getByText("Écran de démonstration")).toBeTruthy();
  });

  it("affiche l'erreur de session sans monter les sources", async () => {
    const calls = stubApi({ "/api/v1/me/profiles": { status: 500, body: { type: "about:blank", title: "Erreur", status: 500, code: "server_error" } } });

    renderWith(<BauxScreen />);

    expect(await screen.findByText("Impossible d’ouvrir votre espace")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Réessayer" })).toBeTruthy();
    expect(calls.some((path) => path.includes("/leases"))).toBe(false);
  });
});
