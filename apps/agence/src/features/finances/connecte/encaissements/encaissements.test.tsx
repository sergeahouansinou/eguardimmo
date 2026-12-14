import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import EncaissementsRoute from "@/app/(espace)/finances/encaissements/page";
import { emptyPage, org, renderScreen, reporting, stubApi } from "@/features/location/testing/harness";
import { expectNoA11yViolations } from "../../../../../test/axe";
import { IDS, collections, eur } from "../testing/fixtures";

const nav = vi.hoisted(() => ({ push: vi.fn(), search: "" }));

vi.mock("@/lib/env", () => ({
  dataSource: "api",
  apiEnv: () => ({ NEXT_PUBLIC_API_URL: "https://api.test", NEXT_PUBLIC_AUTH_URL: "https://auth.test", NEXT_PUBLIC_DATA_SOURCE: "api" }),
}));
vi.mock("next/link", () => ({
  default: ({ href, children, ...props }: { href: string; children?: ReactNode }) => (
    <a href={href} {...props}>{children}</a>
  ),
}));
vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: nav.push, replace: vi.fn(), back: vi.fn(), prefetch: vi.fn() }),
  useSearchParams: () => new URLSearchParams(nav.search),
  usePathname: () => "/finances/encaissements",
}));

beforeEach(() => {
  vi.useFakeTimers({ toFake: ["Date"] });
  vi.setSystemTime(new Date("2026-11-13T10:00:00Z"));
  nav.search = "";
  nav.push.mockClear();
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

const OVERVIEW = reporting("/collections");
const table = () => screen.findByRole("table", { name: "Encaissements" });

describe("encaissements connectés de l’agence", () => {
  it("affiche les KPI, les onglets, les lignes et les actions de la planche", async () => {
    const api = stubApi({ [OVERVIEW]: { body: collections } }, "owner");
    const view = renderScreen(<EncaissementsRoute />);

    const rows = await table();
    expect(within(rows).getAllByText("Lot 4 · 17 avenue des Acacias")).toHaveLength(2);
    expect(within(rows).getByText("Rapproché")).toBeTruthy();
    expect(within(rows).getByText("À rapprocher")).toBeTruthy();
    expect(within(rows).getByText("1 960,00 €")).toBeTruthy();
    expect(screen.getByRole("region", { name: "Encaissé en novembre" }).textContent).toContain("81 %");
    expect(screen.getByRole("region", { name: "Honoraires retenus" }).textContent).toContain("estimation au barème");
    expect(screen.getByRole("button", { name: /Rapprocher/ }).textContent).toContain("chèque d’Inès Laurent");
    expect(screen.getByRole("button", { name: "Importer un relevé" })).toBeTruthy();
    const query = api.callsTo(OVERVIEW)[0]?.search;
    expect(Object.fromEntries(query ?? [])).toEqual({ from: "2026-11-01", to: "2026-11-30", tab: "received", sort: "date", direction: "desc", page: "1", per_page: "25" });
    await expectNoA11yViolations(view.container);
  });

  it("envoie les modes, le raccourci de période et la comparaison au serveur", async () => {
    const api = stubApi({ [OVERVIEW]: { body: collections } }, "owner");
    const user = userEvent.setup();
    renderScreen(<EncaissementsRoute />);
    await table();

    await user.click(screen.getByRole("button", { name: "Mode" }));
    await user.click(screen.getByRole("checkbox", { name: "Virement" }));
    await user.click(screen.getByRole("checkbox", { name: "Prélèvement" }));
    await user.click(screen.getByRole("button", { name: "Fermer" }));
    await waitFor(() => { expect(api.callsTo(OVERVIEW).at(-1)?.search.getAll("method[]")).toEqual(["transfer", "direct_debit"]); });

    await user.click(screen.getByRole("button", { name: /^Période/ }));
    await user.click(screen.getByRole("button", { name: "Mois dernier" }));
    await user.click(screen.getByRole("switch", { name: "Comparer avec : septembre 2026" }));

    await waitFor(() => { expect(api.callsTo(OVERVIEW).at(-1)?.search.get("compare_from")).toBe("2026-09-01"); });
    const last = api.callsTo(OVERVIEW).at(-1)?.search;
    expect([last?.get("from"), last?.get("to"), last?.get("compare_to")]).toEqual(["2026-10-01", "2026-10-31", "2026-09-30"]);
  });

  it("annule un paiement avec un motif, après confirmation", async () => {
    const cancel = org(`/rent/payments/${IDS.payment}/cancel`);
    const api = stubApi({ [OVERVIEW]: { body: collections }, [cancel]: { body: { data: {
      id: IDS.payment, lease_id: IDS.lease, party_id: IDS.tenant, status: "cancelled", method: "transfer", amount: eur(122000), received_on: "2026-11-10",
      reference: null, note: null, cancelled_on: "2026-11-13", cancellation_reason: "Virement rejeté", recorded_at: "2026-11-10T10:00:00+00:00",
      allocations: [], advance: eur(0), replayed: null, receipts: null,
    } } } }, "manager");
    const user = userEvent.setup();
    renderScreen(<EncaissementsRoute />);
    await table();

    await user.click(screen.getByRole("button", { name: "Plus d’actions pour l’encaissement de Olivier Blanc, 10/11/2026" }));
    await user.click(await screen.findByRole("menuitem", { name: "Annuler le paiement" }));
    const dialog = await screen.findByRole("dialog");
    await user.type(within(dialog).getByRole("textbox"), "Virement rejeté");
    expect(api.callsTo(cancel)).toHaveLength(0);
    await user.click(within(dialog).getByRole("button", { name: "Annuler le paiement" }));

    await waitFor(() => { expect(api.callsTo(cancel).filter((call) => call.method === "POST")).toHaveLength(1); });
  });

  it("laisse au comptable la saisie sans l’annulation", async () => {
    stubApi({ [OVERVIEW]: { body: collections } }, "accountant");
    const user = userEvent.setup();
    renderScreen(<EncaissementsRoute />);
    await table();

    await user.click(screen.getByRole("button", { name: "Saisir un paiement" }));
    expect(nav.push).toHaveBeenCalledWith("/finances/encaissements/nouveau");
    await user.click(screen.getByRole("button", { name: "Plus d’actions pour l’encaissement de Olivier Blanc, 10/11/2026" }));
    expect(await screen.findByRole("menuitem", { name: "Voir les paiements du bail" })).toBeTruthy();
    expect(screen.queryByRole("menuitem", { name: "Annuler le paiement" })).toBeNull();
  });

  it("n’affiche aucune ligne quand le serveur refuse", async () => {
    stubApi({ [OVERVIEW]: { status: 403, body: { title: "Action réservée", status: 403, code: "role_forbidden" } } }, "owner");
    renderScreen(<EncaissementsRoute />);

    expect(await screen.findByText("Accès refusé")).toBeTruthy();
    expect(screen.queryByRole("table", { name: "Encaissements" })).toBeNull();
  });

  it("garde la liste de tous les paiements d’un bail", async () => {
    nav.search = `bail=${IDS.lease}`;
    const api = stubApi({ [org("/rent/payments")]: { body: emptyPage } }, "owner");
    renderScreen(<EncaissementsRoute />);

    await waitFor(() => { expect(api.callsTo(org("/rent/payments")).length).toBeGreaterThan(0); });
    expect(api.callsTo(org("/rent/payments"))[0]?.search.get("lease")).toBe(IDS.lease);
    expect(api.callsTo(OVERVIEW)).toHaveLength(0);
  });
});
