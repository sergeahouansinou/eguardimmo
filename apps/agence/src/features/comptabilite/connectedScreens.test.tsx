import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../test/axe";
import { resetNavigation, router } from "../../../test/navigation";
import { problem } from "@/features/org/testing";
import { downloadCsv } from "@/lib/csv";
import { AccountsApiPage } from "./AccountsApiPage";
import * as fixtures from "./api/fixtures";
import { plain, renderLedger, route } from "./api/testing";
import { EntriesApiPage } from "./EntriesApiPage";
import { StatementApiPage } from "./StatementApiPage";

vi.mock("next/navigation", async () => (await import("../../../test/navigation")).navigationMock());
vi.mock("@/lib/csv", async (importOriginal) => ({ ...(await importOriginal<typeof import("@/lib/csv")>()), downloadCsv: vi.fn() }));
vi.mock("@/features/org/today", () => ({ todayIso: () => "2026-11-13" }));

const SLOW = { timeout: 4000 };
const LINES = route("GET", "/accounting/lines");
const MOVEMENTS = `/accounting/leases/${fixtures.IDS.lease}/movements`;

beforeEach(() => {
  resetNavigation();
  vi.mocked(downloadCsv).mockClear();
});

const lastCsv = () => {
  const call = vi.mocked(downloadCsv).mock.calls.at(-1);
  return { name: call?.[0], lines: call?.[1].split("\r\n") ?? [] };
};

describe("écritures connectées", () => {
  const table = () => screen.findByRole("table", { name: "Écritures" }, SLOW);

  it("affiche les lignes, les compteurs par journal et les totaux du serveur", async () => {
    const { container, callsTo } = renderLedger(<EntriesApiPage />);
    const grid = await table();
    expect(plain(grid.textContent)).toContain("2000 · Créances locataires");
    expect(plain(grid.textContent)).toContain("Total1 350,00 €450,00 €");
    expect(screen.getByRole("heading", { level: 1 }).textContent).toBe("Écritures10");
    expect(screen.getByRole("tab", { name: /Opérations diverses/ }).textContent).toContain("3");
    expect(screen.getByRole("tab", { name: /Achats/ }).textContent).toContain("4");
    expect(callsTo("GET", "/accounting/lines")[0]?.query).toMatchObject({ currency: "EUR", order: "date", page: 1, per_page: 25 });
    await expectNoA11yViolations(container);
  });

  it("filtre les journaux par onglet et part du bail de l’adresse", async () => {
    resetNavigation(`bail=${fixtures.IDS.lease}`);
    const user = userEvent.setup();
    const { callsTo } = renderLedger(<EntriesApiPage />);
    await table();
    await user.click(screen.getByRole("tab", { name: /Opérations diverses/ }));
    await waitFor(() => {
      expect(callsTo("GET", "/accounting/lines").at(-1)?.query).toMatchObject({ lease: fixtures.IDS.lease, "journals[0]": "fees", "journals[1]": "deposits", "journals[2]": "recovery", "journals[3]": "adjustments" });
    }, SLOW);
  });

  it("ouvre l’écriture depuis les actions et exporte la sélection", async () => {
    const user = userEvent.setup();
    renderLedger(<EntriesApiPage />);
    const grid = await table();
    await user.click(within(grid).getByRole("button", { name: /Plus d’actions pour 2026-000002/ }));
    await user.click(await screen.findByRole("menuitem", { name: "Voir l’écriture" }));
    expect(router.push).toHaveBeenCalledWith(`/finances/comptabilite/ecritures/${fixtures.IDS.entry}`);
    await user.click(within(grid).getByRole("checkbox", { name: /Sélectionner 2026-000002/ }));
    await user.click(screen.getByRole("button", { name: "Exporter la sélection" }));
    expect(lastCsv().name).toBe("ecritures.csv");
    expect(lastCsv().lines).toHaveLength(2);
  });

  it("propose de réinitialiser quand les filtres ne donnent rien", async () => {
    const user = userEvent.setup();
    renderLedger(<EntriesApiPage />, { [LINES]: () => fixtures.linesPage([]) });
    expect(await screen.findByText("Aucune écriture", {}, SLOW)).toBeTruthy();
    await user.click(screen.getByRole("tab", { name: /Achats/ }));
    await user.click(await screen.findByRole("button", { name: "Réinitialiser les filtres" }, SLOW));
    await waitFor(() => { expect(screen.getByRole("tab", { name: /Toutes/ }).getAttribute("aria-selected")).toBe("true"); });
    expect(screen.queryByRole("button", { name: "Réinitialiser les filtres" })).toBeNull();
  });

  it("affiche la panne sans la transformer en liste vide", async () => {
    renderLedger(<EntriesApiPage />, { [LINES]: () => problem(503, "unavailable", "Indisponible.") });
    expect(await screen.findByRole("button", { name: "Réessayer" }, SLOW)).toBeTruthy();
    expect(screen.queryByText("Aucune écriture")).toBeNull();
  });
});

describe("relevé de compte connecté", () => {
  it("demande un bail avant tout appel", async () => {
    const { callsTo } = renderLedger(<StatementApiPage />);
    expect(await screen.findByText("Choisissez un bail et une période pour afficher le relevé.", {}, SLOW)).toBeTruthy();
    expect(callsTo("GET", MOVEMENTS)).toHaveLength(0);
  });

  it("affiche la synthèse depuis l’entrée, le solde progressif et exporte le relevé", async () => {
    resetNavigation(`bail=${fixtures.IDS.lease}`);
    const user = userEvent.setup();
    const { container, callsTo } = renderLedger(<StatementApiPage />);
    const grid = await screen.findByRole("table", { name: "Mouvements du compte locataire" }, SLOW);
    expect(callsTo("GET", MOVEMENTS)[0]?.query).toMatchObject({ currency: "EUR", from: "2026-09-01", to: "2026-11-13", page: 1, per_page: 25 });
    expect(plain(screen.getByRole("region", { name: "Total réglé" }).textContent)).toBe("Total réglé1 500,00 €75 %");
    expect(plain(screen.getByRole("region", { name: "Dépôt de garantie" }).textContent)).toContain("700,00 €");
    expect(plain(grid.textContent)).toContain("Solde au 13/11/2026");
    expect(plain(grid.textContent)).toContain("+950,00 €");
    expect(screen.getByText("Reste dû par le locataire", { exact: false })).toBeTruthy();
    await expectNoA11yViolations(container);
    await user.click(screen.getByRole("button", { name: "Exporter (CSV)" }));
    await waitFor(() => { expect(downloadCsv).toHaveBeenCalled(); }, SLOW);
    expect(lastCsv().name).toBe("releve-B-2025-009-2026-09-01-2026-11-13.csv");
    expect(lastCsv().lines[1]).toBe("2026-11-01;Loyers;2026-000002;Loyer novembre;450,00;;450,00");
  });

  it("refuse une période inversée sans appel", async () => {
    resetNavigation(`bail=${fixtures.IDS.lease}`);
    const user = userEvent.setup();
    const { callsTo } = renderLedger(<StatementApiPage />);
    await screen.findByRole("table", { name: "Mouvements du compte locataire" }, SLOW);
    await user.clear(screen.getByLabelText("Au"));
    await user.type(screen.getByLabelText("Au"), "2026-01-01");
    expect(await screen.findByText("La date de fin précède la date de début.")).toBeTruthy();
    expect(callsTo("GET", MOVEMENTS).some((call) => call.query?.to === "2026-01-01")).toBe(false);
  });
});

describe("plan comptable connecté", () => {
  it("groupe par classe avec le solde à la date et mène au grand livre", async () => {
    const user = userEvent.setup();
    const { container, callsTo } = renderLedger(<AccountsApiPage />);
    const grid = await screen.findByRole("table", { name: "Plan comptable" }, SLOW);
    expect(plain(grid.textContent)).toContain("Classe 2, comptes de tiers");
    expect(plain(grid.textContent)).toContain("Solde au 13/11/2026");
    expect(plain(grid.textContent)).toContain("11 104,00 € C");
    expect(screen.getByRole("heading", { level: 1 }).textContent).toBe("Plan comptable3");
    expect(callsTo("GET", "/accounting/accounts")[0]?.query).toMatchObject({ as_of: "2026-11-13" });
    await expectNoA11yViolations(container);
    await user.click(within(grid).getByRole("button", { name: "Plus d’actions pour le compte 2000" }));
    await user.click(await screen.findByRole("menuitem", { name: "Voir au grand livre" }));
    expect(router.push).toHaveBeenCalledWith(`/finances/comptabilite/grand-livre?compte=${fixtures.IDS.tenant}`);
  });

  it("filtre par intitulé et exporte les comptes affichés", async () => {
    const user = userEvent.setup();
    renderLedger(<AccountsApiPage />);
    await screen.findByRole("table", { name: "Plan comptable" }, SLOW);
    await user.type(screen.getByRole("searchbox", { name: "Rechercher un compte" }), "mandants");
    expect(screen.getByText("1 compte")).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Exporter (CSV)" }));
    expect(lastCsv()).toMatchObject({ name: "plan-comptable-2026-11-13.csv" });
    expect(lastCsv().lines).toHaveLength(2);
  });
});
