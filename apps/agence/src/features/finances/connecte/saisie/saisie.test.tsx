import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import NouveauRoute from "@/app/(espace)/finances/encaissements/nouveau/page";
import LoyerNouveauRoute from "@/app/(espace)/finances/loyers/paiements/nouveau/page";
import { org, renderScreen, reporting, stubApi } from "@/features/location/testing/harness";
import { expectNoA11yViolations } from "../../../../../test/axe";
import { IDS, eur, preview } from "../testing/fixtures";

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
  usePathname: () => "/finances/encaissements/nouveau",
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

const PREVIEW = reporting("/collections/preview");
const PAYMENTS = org("/rent/payments");
const BALANCE = org(`/rent/leases/${IDS.lease}/balance`);

const balance = { data: { lease_id: IDS.lease, balance: eur(45000), overdue: eur(45000), advance: eur(0), unpaid_count: 1, oldest_unpaid_due_date: "2026-11-05" } };
const recorded = {
  data: {
    id: IDS.payment, lease_id: IDS.lease, party_id: IDS.tenant, status: "recorded", method: "transfer", amount: eur(45000), received_on: "2026-11-13",
    reference: "VIR 13/11", note: null, cancelled_on: null, cancellation_reason: null, recorded_at: "2026-11-13T10:00:00+00:00",
    allocations: [{ installment_id: IDS.installment, amount: eur(45000) }], advance: eur(0), replayed: false, receipts: null,
  },
};

const routes = () => ({ [BALANCE]: { body: balance }, [PREVIEW]: { body: preview(45000) }, [PAYMENTS]: { body: recorded as unknown, status: 201 } });

const postedBodies = (): unknown[] =>
  vi.mocked(fetch).mock.calls.filter(([input, init]) => init?.method === "POST" && String(input instanceof Request ? input.url : input).includes("/rent/payments")).map(([, init]) => JSON.parse(typeof init?.body === "string" ? init.body : "null") as unknown);

describe("saisie d’un encaissement connectée", () => {
  it("montre l’imputation et le reversement calculés par le serveur, puis enregistre", async () => {
    nav.search = `bail=${IDS.lease}`;
    const api = stubApi(routes(), "accountant");
    const user = userEvent.setup();
    const view = renderScreen(<NouveauRoute />);

    expect(await screen.findByRole("heading", { level: 1, name: "Saisir un paiement reçu" })).toBeTruthy();
    await screen.findByText(/Solde au grand livre/);
    await user.type(screen.getByRole("textbox", { name: /Montant reçu/ }), "450");

    expect(await screen.findByText(/Les échéances appelées de Studio 4 seront soldées/)).toBeTruthy();
    expect(screen.getByRole("list", { name: "Affecter à" }).textContent).toContain("450,00 €".replace(" ", "\u00a0"));
    expect(screen.getByText("À reverser à Marc Chevalier")).toBeTruthy();
    expect(screen.getByText(/3 champs obligatoires sur 3 remplis/)).toBeTruthy();
    await waitFor(() => { expect(api.callsTo(PREVIEW).at(-1)?.search.get("amount")).toBe("45000"); });
    await expectNoA11yViolations(view.container);

    await user.click(screen.getByRole("button", { name: "Enregistrer le paiement" }));

    await waitFor(() => { expect(nav.push).toHaveBeenCalledWith(`/finances/loyers/paiements?bail=${IDS.lease}`); });
    expect(postedBodies()).toEqual([expect.objectContaining({ lease_id: IDS.lease, amount: 45000, method: "transfer", received_on: "2026-11-13" })]);
  });

  it("réutilise la même clé d’idempotence quand on renvoie la même saisie", async () => {
    nav.search = `bail=${IDS.lease}`;
    stubApi({ ...routes(), [PAYMENTS]: { status: 503, body: { title: "Indisponible", status: 503, code: "unavailable" } } }, "owner");
    const user = userEvent.setup();
    renderScreen(<LoyerNouveauRoute />);

    await screen.findByText(/Solde au grand livre/);
    await user.type(screen.getByRole("textbox", { name: /Montant reçu/ }), "450");
    await user.click(screen.getByRole("button", { name: "Enregistrer le paiement" }));
    await screen.findByText("Paiement non enregistré");
    await user.click(screen.getByRole("button", { name: "Enregistrer le paiement" }));

    await waitFor(() => { expect(postedBodies()).toHaveLength(2); });
    const [first, second] = postedBodies();
    expect(second).toEqual(first);
    expect(first).toEqual(expect.objectContaining({ idempotency_key: expect.any(String) as string }));
  });

  it("n’envoie rien sans locataire ni montant", async () => {
    const api = stubApi(routes(), "owner");
    const user = userEvent.setup();
    renderScreen(<NouveauRoute />);

    await user.click(await screen.findByRole("button", { name: "Enregistrer le paiement" }));

    expect(screen.getByText("Choisissez le locataire concerné.")).toBeTruthy();
    expect(screen.getByText(/Indiquez un montant strictement positif/)).toBeTruthy();
    expect(api.callsTo(PAYMENTS)).toHaveLength(0);
    expect(api.callsTo(PREVIEW)).toHaveLength(0);
  });
});
