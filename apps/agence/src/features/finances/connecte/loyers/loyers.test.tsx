import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import LoyersRoute from "@/app/(espace)/finances/loyers/page";
import { emptyPage, org, renderScreen, stubApi } from "@/features/location/testing/harness";
import { expectNoA11yViolations } from "../../../../../test/axe";
import { IDS, rentOverview } from "../testing/fixtures";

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
  usePathname: () => "/finances/loyers",
}));

const OVERVIEW = org("/rent/overview");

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

const table = () => screen.findByRole("table", { name: "Loyers du mois" });

describe("loyers connectés de l’agence", () => {
  it("affiche les KPI, les onglets, les lignes et le total servis par l’API", async () => {
    const api = stubApi({ [OVERVIEW]: { body: rentOverview } }, "manager");
    const view = renderScreen(<LoyersRoute />);

    const rows = await table();
    expect(screen.getByRole("heading", { level: 1 }).textContent).toContain("Loyers et quittances");
    expect(within(rows).getByText("Anaïs Roux · 5 rue Vendôme")).toBeTruthy();
    expect(within(rows).getByText("Impayé")).toBeTruthy();
    expect(within(rows).getByText("Avis d’échéance émis")).toBeTruthy();
    expect(within(rows).getByText("Quittance émise")).toBeTruthy();
    expect(within(rows).getByText("1 150,00 €")).toBeTruthy();
    expect(screen.getByRole("region", { name: "Appelé en novembre" }).textContent).toContain("2 échéances");
    expect(screen.getByRole("button", { name: /Voir les dettes/ }).textContent).toMatch(/450\s€/);
    expect(screen.getByRole("tab", { name: /Novembre 2026/ })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Appeler les loyers de décembre" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Générer les quittances" })).toBeTruthy();
    const query = api.callsTo(OVERVIEW)[0]?.search;
    expect(Object.fromEntries(query ?? [])).toEqual({ month: "2026-11", tab: "all", sort: "due_date", direction: "asc", page: "1", per_page: "25" });
    await expectNoA11yViolations(view.container);
  });

  it("envoie l’onglet, le tri et la recherche au serveur", async () => {
    const api = stubApi({ [OVERVIEW]: { body: rentOverview } }, "manager");
    const user = userEvent.setup();
    renderScreen(<LoyersRoute />);
    await table();

    await user.click(screen.getByRole("tab", { name: /Impayées/ }));
    await user.click(screen.getByRole("button", { name: "Reste dû" }));
    await user.type(screen.getByRole("searchbox", { name: "Rechercher un loyer" }), "roux");

    await waitFor(() => { expect(api.callsTo(OVERVIEW).at(-1)?.search.get("q")).toBe("roux"); });
    const last = api.callsTo(OVERVIEW).at(-1)?.search;
    expect(last?.get("tab")).toBe("unpaid");
    expect(last?.get("sort")).toBe("outstanding");
  });

  it("demande confirmation avant d’appeler les loyers", async () => {
    const api = stubApi({ [OVERVIEW]: { body: rentOverview }, [org("/rent/installments/issue-due")]: { body: { data: { issued: 3, failed: [], remaining: false } } } }, "manager");
    const user = userEvent.setup();
    renderScreen(<LoyersRoute />);
    await table();

    await user.click(screen.getByRole("button", { name: "Appeler les loyers de décembre" }));
    const dialog = await screen.findByRole("dialog");
    expect(dialog.textContent).toContain("3 échéances sont concernées");
    expect(api.callsTo(org("/rent/installments/issue-due"))).toHaveLength(0);
    await user.click(within(dialog).getByRole("button", { name: "Émettre les avis" }));

    await waitFor(() => { expect(api.callsTo(org("/rent/installments/issue-due"))).toHaveLength(1); });
  });

  it("laisse au comptable l’encaissement sans les actions de gestion", async () => {
    stubApi({ [OVERVIEW]: { body: rentOverview } }, "accountant");
    const user = userEvent.setup();
    renderScreen(<LoyersRoute />);
    await table();

    expect(screen.queryByRole("button", { name: /Appeler les loyers/ })).toBeNull();
    expect(screen.queryByRole("button", { name: "Générer les quittances" })).toBeNull();
    await user.click(screen.getByRole("button", { name: "Plus d’actions pour Studio 4, Anaïs Roux" }));
    await user.click(await screen.findByRole("menuitem", { name: "Enregistrer un paiement" }));

    expect(nav.push).toHaveBeenCalledWith(`/finances/loyers/paiements/nouveau?bail=${IDS.lease}`);
  });

  it("garde les dernières lignes et avertit quand le serveur limite le débit", async () => {
    const routes = { [OVERVIEW]: { status: 200, body: rentOverview as unknown } };
    const api = stubApi(routes, "manager");
    const user = userEvent.setup();
    renderScreen(<LoyersRoute />);
    await table();
    const fetchMock = vi.mocked(fetch);
    const served = fetchMock.getMockImplementation();
    fetchMock.mockImplementation((input, init) => {
      const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.toString() : input.url);
      if (url.pathname !== OVERVIEW) return served?.(input, init) ?? Promise.reject(new Error("route"));
      return Promise.resolve(new Response(JSON.stringify({ title: "Trop de requêtes", status: 429, code: "too_many_requests" }), { status: 429, headers: { "Content-Type": "application/problem+json" } }));
    });

    await user.click(screen.getByRole("tab", { name: /Impayées/ }));

    expect(await screen.findByText("Affichage non actualisé")).toBeTruthy();
    expect(screen.getByRole("table", { name: "Loyers du mois" })).toBeTruthy();
    expect(api.callsTo(OVERVIEW).length).toBeGreaterThan(0);
  });

  it("garde la liste détaillée par bail, par date et les annulées", async () => {
    nav.search = "vue=historique";
    const api = stubApi({ [org("/rent/installments")]: { body: emptyPage } }, "manager");
    renderScreen(<LoyersRoute />);

    expect(await screen.findByRole("link", { name: "Revenir aux loyers du mois" })).toBeTruthy();
    await waitFor(() => { expect(api.callsTo(org("/rent/installments")).length).toBeGreaterThan(0); });
    expect(api.callsTo(OVERVIEW)).toHaveLength(0);
  });
});
