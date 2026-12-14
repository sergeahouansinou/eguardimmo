import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { CongesScreen, EtatsLieuxScreen } from "@/features/gestion/screens";
import { renderScreen, reporting, responses, stubApi } from "./testing/harness";

const shared = vi.hoisted(() => ({ search: "" }));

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
  useSearchParams: () => new URLSearchParams(shared.search),
  usePathname: () => "/baux/conges",
}));

const routes = {
  [reporting("/notices")]: { body: responses.notices },
  [reporting("/inspections")]: { body: responses.inspections },
};

const user = () => userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
const noticeLease = responses.detailNotice.data;

beforeEach(() => {
  vi.useFakeTimers({ toFake: ["Date"] });
  vi.setSystemTime(new Date("2026-11-16T10:00:00"));
  shared.search = "";
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

describe("demandes de congé connectées", () => {
  it("affiche les indicateurs, les onglets et le congé servi par l'API", async () => {
    const { callsTo } = stubApi(routes);

    renderScreen(<CongesScreen />);

    const table = await screen.findByRole("table", { name: "Demandes de congé" });
    expect(within(table).getByText("Dorothée Marin")).toBeTruthy();
    expect(within(table).getByText("3 mois")).toBeTruthy();
    expect(within(table).getByText("01/02/2027")).toBeTruthy();
    expect(within(table).getByText("Réalisé le 16/11/2026")).toBeTruthy();
    expect(within(table).getByText("Préavis en cours")).toBeTruthy();
    expect(screen.getByText("Annonces à publier")).toBeTruthy();
    expect(screen.getByText("États des lieux à planifier")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Enregistrer un congé" })).toBeTruthy();
    expect(callsTo(reporting("/notices"))[0]?.search.get("view")).toBe("current");
  });

  it("demande la vue à valider et limite la liste au bail de l'adresse", async () => {
    shared.search = `bail=${noticeLease.id}`;
    const { callsTo } = stubApi(routes);

    renderScreen(<CongesScreen />);
    await screen.findByRole("table", { name: "Demandes de congé" });
    expect(callsTo(reporting("/notices"))[0]?.search.get("lease")).toBe(noticeLease.id);

    await user().click(screen.getByRole("tab", { name: /À valider/ }));
    await waitFor(() => {
      expect(callsTo(reporting("/notices")).some((call) => call.search.get("view") === "to_validate")).toBe(true);
    });
  });

  it("n'interroge pas les congés pour un comptable", async () => {
    const { calls } = stubApi(routes, "accountant");

    renderScreen(<CongesScreen />);

    expect(await screen.findByText("Page indisponible pour votre rôle")).toBeTruthy();
    expect(calls.some((call) => call.path.includes("notice"))).toBe(false);
  });
});

describe("états des lieux connectés", () => {
  it("affiche la liste servie par l'API avec ses actions", async () => {
    const { callsTo } = stubApi(routes);

    renderScreen(<EtatsLieuxScreen />);

    const table = await screen.findByRole("table", { name: "États des lieux" });
    expect(within(table).getByRole("link", { name: "LOT-15865" }).getAttribute("href")).toBe(`/baux/etats-des-lieux/${responses.inspections.data[0]?.id ?? ""}`);
    expect(within(table).getByText("Sortie")).toBeTruthy();
    expect(within(table).getByText("Lucas Bonneau · Un mandataire")).toBeTruthy();
    expect(within(table).getByText("Non signé")).toBeTruthy();
    expect(within(table).getByText("Brouillon")).toBeTruthy();
    expect(screen.getByRole("tab", { name: /Non signés/ })).toBeTruthy();
    expect(callsTo(reporting("/inspections"))[0]?.search.get("sort")).toBe("date");
  });

  it("filtre sur les brouillons et sur le bail de l'adresse", async () => {
    shared.search = `bail=${noticeLease.id}`;
    const { callsTo } = stubApi(routes);

    renderScreen(<EtatsLieuxScreen />);
    await screen.findByRole("table", { name: "États des lieux" });
    expect(callsTo(reporting("/inspections"))[0]?.search.get("lease")).toBe(noticeLease.id);

    await user().click(screen.getByRole("button", { name: /Plus de filtres/ }));
    await user().click(await screen.findByRole("checkbox", { name: "Brouillons" }));
    await waitFor(() => {
      expect(callsTo(reporting("/inspections")).some((call) => call.search.get("published") === "0")).toBe(true);
    });
  });

  it("signale un rôle non autorisé", async () => {
    stubApi(routes, "accountant");

    renderScreen(<EtatsLieuxScreen />);

    expect(await screen.findByText("Page indisponible pour votre rôle")).toBeTruthy();
  });
});
