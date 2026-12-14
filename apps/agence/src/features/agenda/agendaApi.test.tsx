import { screen, waitFor } from "@testing-library/react";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { AgendaScreen } from "@/features/gestion/screens";
import { ORG, org, renderScreen, reporting, responses, stubApi } from "@/features/location/testing/harness";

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
  usePathname: () => "/agenda",
}));

const organization = { body: { data: { id: ORG, kind: "agency", name: "Agence Soleil", country: "FR", currency: "EUR", timezone: "Europe/Paris", two_factor_required: false } } };
const inspection = responses.inspections.data[0];

beforeEach(() => {
  vi.useFakeTimers({ toFake: ["Date"] });
  vi.setSystemTime(new Date("2026-11-16T10:00:00Z"));
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

describe("agenda connecté de l'agence", () => {
  it("place les états des lieux de la période, bornes incluses, avec leur fiche", async () => {
    const { callsTo } = stubApi({ [org("")]: organization, [reporting("/inspections")]: { body: responses.inspections } });

    renderScreen(<AgendaScreen />);

    const link = await screen.findByRole("link", { name: /État des lieux de sortie/ }, { timeout: 4000 });
    expect(link.getAttribute("href")).toBe(`/baux/etats-des-lieux/${inspection?.id ?? ""}`);
    expect(link.textContent).toContain("LOT-15865, Dorothée Marin");
    const search = callsTo(reporting("/inspections"))[0]?.search;
    expect([search?.get("date_from"), search?.get("date_to"), search?.get("per_page")]).toEqual(["2026-11-16", "2026-11-22", "100"]);
  });

  it("dit que les états des lieux sont masqués quand le rôle n'y a pas accès", async () => {
    stubApi({ [org("")]: organization, [reporting("/inspections")]: { status: 403, body: { type: "about:blank", title: "x", status: 403, code: "forbidden", detail: "Accès refusé" } } });

    renderScreen(<AgendaScreen />);

    await waitFor(() => { expect(screen.getByText("États des lieux : masqués, votre rôle n’y donne pas accès.")).toBeTruthy(); }, { timeout: 4000 });
  });
});
