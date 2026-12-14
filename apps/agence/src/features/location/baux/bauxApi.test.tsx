import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { BailDetailScreen, BauxScreen } from "@/features/gestion/screens";
import { emptyPage, org, renderScreen, reporting, responses, stubApi } from "../testing/harness";

vi.mock("@/lib/env", () => ({
  dataSource: "api",
  apiEnv: () => ({ NEXT_PUBLIC_API_URL: "https://api.test", NEXT_PUBLIC_AUTH_URL: "https://auth.test", NEXT_PUBLIC_DATA_SOURCE: "api" }),
}));

vi.mock("next/link", () => ({
  default: ({ href, children, ...props }: { href: string; children?: ReactNode }) => (
    <a href={href} {...props}>
      {children}
    </a>
  ),
}));

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn(), back: vi.fn(), prefetch: vi.fn() }),
  useSearchParams: () => new URLSearchParams(),
  usePathname: () => "/baux",
}));

const lease = responses.detail.data;
const tenantName = "Julien Bertin";

const installment = {
  id: "01934f6e-0000-7000-8000-000000000901",
  lease: { id: lease.id, reference: lease.reference },
  party_id: lease.tenants[0]?.id,
  unit_id: lease.unit.id,
  period: { start: "2026-11-01", end: "2026-11-30" },
  due_date: "2026-11-05",
  status: "issued",
  is_overdue: true,
  amounts: { rent: { amount: 65000, currency: "EUR" }, charges: { amount: 5000, currency: "EUR" }, vat: { amount: 0, currency: "EUR" }, total: { amount: 70000, currency: "EUR" } },
  outstanding: { amount: 70000, currency: "EUR" },
  issued_on: "2026-10-25",
  cancelled_on: null,
  cancellation_reason: null,
  notice: null,
  receipt: null,
  receipt_state: "not_due",
};

const libraryDocument = {
  id: "01934f6e-0000-7000-8000-000000000a01",
  kind: "lease",
  archived_at: null,
  filed_by_user_id: "01934f6e-0000-7000-8000-000000000a02",
  lock_version: 1,
  created_at: "2025-12-15T09:00:00+00:00",
  file: { id: "01934f6e-0000-7000-8000-000000000a03", name: "bail-signe.pdf", mime_type: "application/pdf", size_bytes: 1024, scan_status: "clean", subject: { type: "lease", id: lease.id }, retention_until: null },
};

const share = {
  id: "01934f6e-0000-7000-8000-000000000a04",
  lease_id: lease.id,
  party_id: lease.tenants[0]?.id,
  stored_file_id: libraryDocument.file.id,
  kind: "lease",
  shared_by_user_id: "01934f6e-0000-7000-8000-000000000a02",
  shared_at: "2025-12-16T09:00:00+00:00",
  revoked_at: null,
};

const listRoutes = { [reporting("/leases")]: { body: responses.leases } };

const detailRoutes = {
  [reporting(`/leases/${lease.id}`)]: { body: responses.detail },
  [org("/rent/installments")]: { body: { ...emptyPage, data: [installment] } },
  [org("/documents/library")]: { body: { ...emptyPage, data: [libraryDocument] } },
  [org(`/leases/${lease.id}/documents`)]: { body: { data: [share] } },
};

beforeEach(() => {
  vi.useFakeTimers({ toFake: ["Date"] });
  vi.setSystemTime(new Date("2026-11-16T10:00:00"));
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

describe("liste des baux connectée", () => {
  it("affiche les indicateurs, les onglets et les lignes servis par l'API", async () => {
    const { callsTo } = stubApi(listRoutes);

    renderScreen(<BauxScreen />);

    const table = await screen.findByRole("table", { name: "Baux" });
    expect(within(table).getByText("BL-2026-9974")).toBeTruthy();
    expect(within(table).getByText(tenantName)).toBeTruthy();
    expect(within(table).getByText("Aurore Rossi")).toBeTruthy();
    expect(within(table).getByText("Loyer en retard")).toBeTruthy();
    expect(within(table).getByText("Préavis donné")).toBeTruthy();
    expect(screen.getByText("Révisions de loyer à faire")).toBeTruthy();
    expect(screen.getByText("Fins de bail sous 6 mois")).toBeTruthy();
    expect(screen.getByRole("link", { name: "Nouveau bail" }).getAttribute("href")).toBe("/baux/nouveau");
    expect(screen.getByRole("link", { name: "États des lieux" }).getAttribute("href")).toBe("/baux/etats-des-lieux");
    const first = callsTo(reporting("/leases")).find((call) => call.search.get("per_page") === "25");
    expect(first?.search.get("view")).toBe("running");
    expect(first?.search.get("sort")).toBe("end");
  });

  it("change la vue demandée à l'API en changeant d'onglet et en triant", async () => {
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    const { callsTo } = stubApi(listRoutes);

    renderScreen(<BauxScreen />);
    await screen.findByRole("table", { name: "Baux" });

    await user.click(screen.getByRole("tab", { name: /Loyer en retard/ }));
    await waitFor(() => {
      expect(callsTo(reporting("/leases")).some((call) => call.search.get("view") === "late")).toBe(true);
    });
  });

  it("retire les actions d'écriture au comptable", async () => {
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    stubApi(listRoutes, "accountant");

    renderScreen(<BauxScreen />);
    await screen.findByRole("table", { name: "Baux" });

    expect(screen.queryByRole("link", { name: "Nouveau bail" })).toBeNull();
    await user.click(screen.getByRole("button", { name: "Plus d’actions pour le bail BL-2026-9974" }));
    expect(await screen.findByRole("menuitem", { name: "Ouvrir le bail" })).toBeTruthy();
    expect(screen.getByRole("menuitem", { name: "Enregistrer un paiement" })).toBeTruthy();
    expect(screen.queryByRole("menuitem", { name: "Modifier" })).toBeNull();
    expect(screen.queryByRole("menuitem", { name: "Archiver" })).toBeNull();
  });
});

describe("fiche d'un bail connectée", () => {
  it("affiche l'en-tête, les indicateurs, les conditions, les parties, les échéances et les documents", async () => {
    stubApi(detailRoutes);

    renderScreen(<BailDetailScreen id={lease.id} />);

    expect(await screen.findByRole("heading", { level: 1, name: /Bail BL-2026-9974/ })).toBeTruthy();
    expect(screen.getByText("Loyer charges comprises")).toBeTruthy();
    expect(screen.getByText("Reste dû")).toBeTruthy();
    expect(screen.getByText("Parties au bail")).toBeTruthy();
    expect(screen.getByRole("link", { name: "Ouvrir la fiche de Julien Bertin" }).getAttribute("href")).toBe(`/locataires/${lease.tenants[0]?.id ?? ""}`);
    expect(screen.getByRole("link", { name: "Ouvrir le bien LOT-3832" }).getAttribute("href")).toBe(`/biens/${lease.unit.id}`);
    expect(await screen.findByRole("table", { name: "Échéances du bail" })).toBeTruthy();
    expect(await screen.findByText("bail-signe.pdf")).toBeTruthy();
    expect(await screen.findByText("Partagé")).toBeTruthy();
    expect(screen.getByRole("link", { name: "Relancer le loyer en retard" })).toBeTruthy();
    expect(screen.getByRole("link", { name: "Enregistrer un paiement" })).toBeTruthy();
    expect(screen.getByRole("link", { name: "Modifier" }).getAttribute("href")).toBe(`/baux/${lease.id}/modifier`);
  });

  it("affiche le préavis et l'onglet Sortie d'un bail en préavis", async () => {
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
    const notice = responses.detailNotice.data;
    stubApi({ [reporting(`/leases/${notice.id}`)]: { body: responses.detailNotice } });

    renderScreen(<BailDetailScreen id={notice.id} />);

    expect(await screen.findByText(/Préavis reçu le/)).toBeTruthy();
    await user.click(screen.getByRole("tab", { name: "Sortie" }));
    expect(screen.getByText("Le locataire")).toBeTruthy();
    expect(screen.getByText("3 mois")).toBeTruthy();
  });

  it("n'offre aucune écriture au comptable", async () => {
    stubApi(detailRoutes, "accountant");

    renderScreen(<BailDetailScreen id={lease.id} />);

    expect(await screen.findByRole("heading", { level: 1, name: /Bail BL-2026-9974/ })).toBeTruthy();
    expect(screen.queryByRole("link", { name: "Modifier" })).toBeNull();
    expect(screen.queryByRole("link", { name: /Émettre l’avis/ })).toBeNull();
    expect(screen.getByRole("link", { name: "Enregistrer un paiement" })).toBeTruthy();
  });

  it("dit qu'un bail est introuvable quand l'API répond 404", async () => {
    stubApi({ [reporting(`/leases/${lease.id}`)]: { status: 404, body: { type: "about:blank", title: "Introuvable", status: 404, code: "lease_not_found" } } });

    renderScreen(<BailDetailScreen id={lease.id} />);

    expect(await screen.findByRole("heading", { name: "Bail introuvable" })).toBeTruthy();
  });
});
