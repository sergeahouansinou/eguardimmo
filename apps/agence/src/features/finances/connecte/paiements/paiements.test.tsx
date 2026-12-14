import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import PaiementsRoute from "@/app/(espace)/finances/paiements-en-ligne/page";
import { emptyPage, org, renderScreen, stubApi } from "@/features/location/testing/harness";
import { expectNoA11yViolations } from "../../../../../test/axe";
import { IDS, onlineOverview } from "../testing/fixtures";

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
  usePathname: () => "/finances/paiements-en-ligne",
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

const OVERVIEW = org("/online-payments/overview");
const table = () => screen.findByRole("table", { name: "Paiements en ligne" });

describe("paiements en ligne connectés de l’agence", () => {
  it("affiche les KPI, les onglets et les lignes servis par l’API", async () => {
    const api = stubApi({ [OVERVIEW]: { body: onlineOverview } }, "owner");
    const view = renderScreen(<PaiementsRoute />);

    const rows = await table();
    expect(within(rows).getByText("Apt 5")).toBeTruthy();
    expect(within(rows).getByText("Payé")).toBeTruthy();
    expect(within(rows).getByText("Échec : card_declined")).toBeTruthy();
    expect(within(rows).getByText("10,73 €")).toBeTruthy();
    expect(screen.getByRole("button", { name: /Échoués.*Voir/ }).textContent).toContain("Anaïs Roux, carte refusée");
    expect(screen.getByRole("button", { name: "Compte de paiement" })).toBeTruthy();
    expect(screen.queryByRole("button", { name: /Relancer/ })).toBeNull();
    const query = api.callsTo(OVERVIEW)[0]?.search;
    expect(Object.fromEntries(query ?? [])).toEqual({ tab: "all", sort: "date", direction: "desc", page: "1", per_page: "25" });
    await expectNoA11yViolations(view.container);
  });

  it("ouvre les échecs depuis la carte et filtre par moyen", async () => {
    const api = stubApi({ [OVERVIEW]: { body: onlineOverview } }, "manager");
    const user = userEvent.setup();
    renderScreen(<PaiementsRoute />);
    await table();

    expect(screen.queryByRole("button", { name: "Compte de paiement" })).toBeNull();
    await user.click(screen.getByRole("button", { name: /Échoués.*Voir/ }));
    await user.click(screen.getByRole("button", { name: "Moyen" }));
    await user.click(screen.getByRole("checkbox", { name: "Carte bancaire" }));

    await waitFor(() => { expect(api.callsTo(OVERVIEW).at(-1)?.search.get("method")).toBe("card"); });
    expect(api.callsTo(OVERVIEW).at(-1)?.search.get("tab")).toBe("failed");
  });

  it("garde la liste détaillée d’un bail, avec la référence du prestataire", async () => {
    nav.search = `bail=${IDS.lease}`;
    const api = stubApi({ [org("/online-payments")]: { body: emptyPage } }, "manager");
    renderScreen(<PaiementsRoute />);

    expect(await screen.findByRole("link", { name: "Revenir à tous les paiements en ligne" })).toBeTruthy();
    await waitFor(() => { expect(api.callsTo(org("/online-payments")).length).toBeGreaterThan(0); });
    expect(api.callsTo(OVERVIEW)).toHaveLength(0);
  });
});
