import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../test/axe";
import { resetNavigation, router } from "../../../test/navigation";
import { problem } from "@/features/org/testing";
import { downloadCsv } from "@/lib/csv";
import * as fixtures from "./api/fixtures";
import { plain, renderLedger, route } from "./api/testing";
import { GrandLivrePage } from "./GrandLivrePage";

vi.mock("next/navigation", async () => (await import("../../../test/navigation")).navigationMock());
vi.mock("@/lib/csv", async (importOriginal) => ({ ...(await importOriginal<typeof import("@/lib/csv")>()), downloadCsv: vi.fn() }));

const SLOW = { timeout: 4000 };
const TABLE = "Grand livre, Créances locataires";

beforeEach(() => {
  resetNavigation();
  vi.mocked(downloadCsv).mockClear();
});

const table = () => screen.findByRole("table", { name: TABLE }, SLOW);

describe("grand livre connecté", () => {
  it("affiche le compte locataires par tiers, avec sous-totaux, total et synthèse", async () => {
    const { container, callsTo } = renderLedger(<GrandLivrePage />);
    const grid = await table();
    const text = plain(grid.textContent);
    expect(text).toContain("2000 · Anaïs Roux · Studio 4");
    expect(text).toContain("Ouverture : 50,00 € D");
    expect(text).toContain("Total Anaïs Roux");
    expect(text).toContain("Total 2000 Créances locataires");
    expect(text).toContain("1 260,00 € D");
    expect(callsTo("GET", "/accounting/lines")[0]?.query).toMatchObject({ currency: "EUR", order: "party", account: fixtures.IDS.tenant, page: 1, per_page: 25 });
    expect(plain(screen.getByRole("button", { name: /Dettes locataires/ }).textContent)).toContain("3 comptes débiteurs");
    await waitFor(() => { expect(plain(screen.getByRole("region", { name: "Dû aux mandants" }).textContent)).toContain("à reverser le 15/11"); });
    await waitFor(() => { expect(plain(screen.getByRole("region", { name: "Banque mandants" }).textContent)).toContain("rapproché au 10/11"); });
    expect(within(screen.getByRole("region", { name: "Comptes" })).getByRole("link", { name: "Plan comptable" }).getAttribute("href")).toBe("/finances/comptabilite");
    await expectNoA11yViolations(container);
  });

  it("dit non vérifiable au lieu d’inventer quand une synthèse annexe est en panne", async () => {
    renderLedger(<GrandLivrePage />, {
      [route("GET", "/reporting/funds/payouts")]: () => problem(403, "forbidden", "x"),
      [route("GET", "/banking/overview")]: () => problem(503, "unavailable", "x"),
    });
    await waitFor(() => { expect(screen.getByRole("region", { name: "Dû aux mandants" }).textContent).toContain("date de reversement non vérifiable"); }, SLOW);
    await waitFor(() => { expect(screen.getByRole("region", { name: "Banque mandants" }).textContent).toContain("rapprochement non vérifiable"); }, SLOW);
  });

  it("annonce une période sans mouvement sans la confondre avec une erreur", async () => {
    renderLedger(<GrandLivrePage />, { [route("GET", "/accounting/lines")]: () => fixtures.linesPage([]) });
    expect(await screen.findByText("Aucune écriture sur la période", {}, SLOW)).toBeTruthy();
  });

  it("distingue une panne d’un résultat vide et propose de réessayer", async () => {
    const user = userEvent.setup();
    let failed = false;
    renderLedger(<GrandLivrePage />, {
      [route("GET", "/accounting/lines")]: () => {
        if (failed) return fixtures.linesPage([fixtures.callLine]);
        failed = true;
        return problem(503, "unavailable", "Le serveur est injoignable.");
      },
    });
    await user.click(await screen.findByRole("button", { name: "Réessayer" }, SLOW));
    expect(await table()).toBeTruthy();
  });

  it("envoie la recherche, les raccourcis et le filtre débiteur au serveur", async () => {
    const user = userEvent.setup();
    const { callsTo } = renderLedger(<GrandLivrePage />);
    await table();
    const last = () => callsTo("GET", "/accounting/lines").at(-1)?.query;
    await user.type(screen.getByRole("searchbox", { name: "Rechercher dans le grand livre" }), "roux");
    await waitFor(() => { expect(last()).toMatchObject({ q: "roux", in: "all" }); }, SLOW);
    await user.click(screen.getByRole("button", { name: "Non lettrées" }));
    await waitFor(() => { expect(last()).toMatchObject({ lettering: "open", third_party: 1 }); }, SLOW);
    await user.click(screen.getByRole("button", { name: "Comptes débiteurs (dettes)" }));
    await waitFor(() => { expect(last()).toMatchObject({ debtors_only: 1, account: fixtures.IDS.tenant }); }, SLOW);
    await user.click(screen.getByRole("button", { name: "Tout effacer" }));
    await waitFor(() => { expect(last()).toMatchObject({ order: "date", account: undefined }); }, SLOW);
  });

  it("montre la balance des comptes de la période et renvoie vers la balance âgée", async () => {
    const user = userEvent.setup();
    renderLedger(<GrandLivrePage />);
    await table();
    await user.click(screen.getByRole("tab", { name: "Balance des comptes" }));
    const trial = await screen.findByRole("table", { name: "Balance des comptes" }, SLOW);
    expect(plain(trial.textContent)).toContain("Solde d’ouverture");
    expect(plain(trial.textContent)).toContain("200,00 € D");
    await user.click(screen.getByRole("tab", { name: "Balance âgée" }));
    expect(router.push).toHaveBeenCalledWith("/finances/impayes/balance-agee");
  });

  it("exporte toutes les lignes du filtre en CSV", async () => {
    const user = userEvent.setup();
    renderLedger(<GrandLivrePage />);
    await table();
    await user.click(screen.getByRole("button", { name: "Exporter (CSV)" }));
    await waitFor(() => { expect(downloadCsv).toHaveBeenCalledTimes(1); }, SLOW);
    const [name, content] = vi.mocked(downloadCsv).mock.calls[0] ?? ["", ""];
    expect(name).toBe("grand-livre-2000-2026-09-01-2026-11-13.csv");
    expect(content.split("\r\n")[1]).toBe("2026-11-01;Loyers;2026-000002;2000 Créances locataires;Anaïs Roux;Loyer novembre;450,00;;450,00;;");
  });
});

describe("lettrage", () => {
  async function select(user: ReturnType<typeof userEvent.setup>, ...names: RegExp[]) {
    const grid = await table();
    for (const name of names) await user.click(within(grid).getByRole("checkbox", { name }));
    return screen.getByRole("region", { name: "Actions groupées" });
  }

  it("lettre un débit et un crédit égaux puis recharge le grand livre", async () => {
    const user = userEvent.setup();
    const { callsTo } = renderLedger(<GrandLivrePage />, { [route("POST", "/accounting/ledger/matches")]: () => ({ data: { id: fixtures.IDS.match, code: "A" } }) });
    const bar = await select(user, /Sélectionner 2026-000002/, /Sélectionner 2026-000003/);
    expect(within(bar).getByText("Les débits égalent les crédits : vous pouvez lettrer.")).toBeTruthy();
    const before = callsTo("GET", "/accounting/lines").length;
    await user.click(within(bar).getByRole("button", { name: "Lettrer" }));
    expect(await screen.findByText("Lignes lettrées sous le code A.", {}, SLOW)).toBeTruthy();
    expect(callsTo("POST", "/accounting/ledger/matches")[0]?.body).toEqual({ line_ids: [fixtures.IDS.call, fixtures.IDS.payment] });
    await waitFor(() => { expect(callsTo("GET", "/accounting/lines").length).toBeGreaterThan(before); });
    await waitFor(() => { expect(screen.queryByRole("region", { name: "Actions groupées" })).toBeNull(); });
  });

  it("bloque le lettrage d’une sélection déséquilibrée et indique l’écart", async () => {
    const user = userEvent.setup();
    const { callsTo } = renderLedger(<GrandLivrePage />);
    const bar = await select(user, /Sélectionner 2026-000002/, /Sélectionner 2026-000004/);
    expect(plain(within(bar).getByRole("status", { name: "État du lettrage" }).textContent)).toBe("Écart de 1 350,00 € : les débits doivent égaler les crédits.");
    expect(within(bar).getByRole("button", { name: "Lettrer" })).toHaveProperty("disabled", true);
    expect(callsTo("POST", "/accounting/ledger/matches")).toHaveLength(0);
  });

  it("affiche l’erreur du serveur quand une ligne vient d’être lettrée ailleurs", async () => {
    const user = userEvent.setup();
    renderLedger(<GrandLivrePage />, { [route("POST", "/accounting/ledger/matches")]: () => problem(409, "ledger_match_line_taken", "x") });
    const bar = await select(user, /Sélectionner 2026-000002/, /Sélectionner 2026-000003/);
    await user.click(within(bar).getByRole("button", { name: "Lettrer" }));
    expect(await screen.findByText("Une des lignes est déjà lettrée : actualisez le grand livre.", {}, SLOW)).toBeTruthy();
  });

  it("délettre après confirmation, et pas si on annule", async () => {
    const user = userEvent.setup();
    const matched = { match: { id: fixtures.IDS.match, code: "A" } };
    const { callsTo } = renderLedger(<GrandLivrePage />, {
      [route("GET", "/accounting/lines")]: () => fixtures.linesPage([{ ...fixtures.callLine, ...matched }]),
      [route("DELETE", `/accounting/ledger/matches/${fixtures.IDS.match}`)]: () => null,
    });
    const grid = await table();
    await user.click(within(grid).getByRole("button", { name: "Délettrer le lettrage A" }));
    await user.click(await screen.findByRole("button", { name: "Annuler" }));
    expect(callsTo("DELETE", `/accounting/ledger/matches/${fixtures.IDS.match}`)).toHaveLength(0);
    await user.click(within(await table()).getByRole("button", { name: "Délettrer le lettrage A" }));
    await user.click(await screen.findByRole("button", { name: "Délettrer" }));
    expect(await screen.findByText("Lettrage A supprimé.", {}, SLOW)).toBeTruthy();
  });
});
