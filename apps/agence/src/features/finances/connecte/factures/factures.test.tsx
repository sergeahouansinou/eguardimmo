import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import FacturesRoute from "@/app/(espace)/finances/factures/page";
import { emptyPage, org, renderScreen, stubApi } from "@/features/location/testing/harness";
import { expectNoA11yViolations } from "../../../../../test/axe";
import { IDS, invoiceOverview } from "../testing/fixtures";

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
  usePathname: () => "/finances/factures",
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

const OVERVIEW = org("/invoices/overview");
const table = () => screen.findByRole("table", { name: "Factures" });
const row = (name: string) => screen.getByRole("button", { name: `Plus d’actions pour ${name}` });

describe("factures connectées de l’agence", () => {
  it("affiche les KPI, les onglets, les colonnes et les totaux servis par l’API", async () => {
    const api = stubApi({ [OVERVIEW]: { body: invoiceOverview } }, "owner");
    const view = renderScreen(<FacturesRoute />);

    const rows = await table();
    expect(within(rows).getByRole("link", { name: "F-2026-0148" }).getAttribute("href")).toBe(`/finances/factures/${IDS.invoice}`);
    expect(within(rows).getByText("Envoyée")).toBeTruthy();
    expect(within(rows).getAllByText("Brouillon").length).toBeGreaterThan(0);
    expect(within(rows).getByText("190,80 €")).toBeTruthy();
    expect(screen.getByRole("region", { name: "Facturé en novembre" }).textContent).toMatch(/95,40\s€ TTC/);
    expect(screen.getByRole("tab", { name: /Brouillons/ }).textContent).toContain("1");
    const query = api.callsTo(OVERVIEW)[0]?.search;
    expect(Object.fromEntries(query ?? [])).toEqual({ tab: "all", sort: "issued_on", direction: "desc", page: "1", per_page: "25" });
    await expectNoA11yViolations(view.container);
  });

  it("garde la confirmation d’émission depuis le menu de la ligne", async () => {
    const issue = org(`/invoices/${IDS.draft}/issue`);
    const api = stubApi({ [OVERVIEW]: { body: invoiceOverview } }, "owner");
    const user = userEvent.setup();
    renderScreen(<FacturesRoute />);
    await table();

    await user.click(row("Brouillon, Marc Chevalier"));
    await user.click(await screen.findByRole("menuitem", { name: "Émettre la facture" }));
    const dialog = await screen.findByRole("dialog");
    expect(api.callsTo(issue)).toHaveLength(0);
    await user.click(within(dialog).getByRole("button", { name: "Émettre la facture" }));

    await waitFor(() => { expect(api.callsTo(issue).filter((call) => call.method === "POST")).toHaveLength(1); });
  });

  it("ne propose pas d’avoir au gestionnaire", async () => {
    stubApi({ [OVERVIEW]: { body: invoiceOverview } }, "manager");
    const user = userEvent.setup();
    renderScreen(<FacturesRoute />);
    await table();

    await user.click(row("F-2026-0148, Marc Chevalier"));

    expect(await screen.findByRole("menuitem", { name: "Enregistrer un règlement" })).toBeTruthy();
    expect(screen.queryByRole("menuitem", { name: "Émettre un avoir" })).toBeNull();
  });

  it("reprend le destinataire de l’adresse et convertit le montant en unités mineures", async () => {
    nav.search = `destinataire=${IDS.mandant}`;
    const api = stubApi({ [OVERVIEW]: { body: invoiceOverview } }, "owner");
    const user = userEvent.setup();
    renderScreen(<FacturesRoute />);
    await table();

    await user.click(screen.getByRole("button", { name: "Montant" }));
    await user.type(screen.getByRole("textbox", { name: /Montant minimum/ }), "95,40");

    await waitFor(() => { expect(api.callsTo(OVERVIEW).at(-1)?.search.get("amount_min")).toBe("9540"); });
    expect(api.callsTo(OVERVIEW).at(-1)?.search.get("party")).toBe(IDS.mandant);
  });

  it("garde la liste détaillée avec les brouillons abandonnés", async () => {
    nav.search = "vue=historique";
    const api = stubApi({ [org("/invoices")]: { body: emptyPage } }, "owner");
    renderScreen(<FacturesRoute />);

    expect(await screen.findByRole("link", { name: "Revenir aux factures" })).toBeTruthy();
    await waitFor(() => { expect(api.callsTo(org("/invoices")).length).toBeGreaterThan(0); });
    expect(api.callsTo(OVERVIEW)).toHaveLength(0);
  });
});
