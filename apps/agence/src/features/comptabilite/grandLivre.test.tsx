import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../test/axe";
import { resetNavigation } from "../../../test/navigation";
import { OrgApiError } from "@/features/org/errors";
import { renderOrg } from "@/features/org/testRender";
import { ComptabiliteSourceProvider } from "./ComptabiliteSourceProvider";
import { createDemoComptabilite } from "./demo";
import { GrandLivrePage } from "./GrandLivrePage";
import { ledgerAfter, ledgerBefore, ledgerMatch } from "./ledger.fixtures";
import { ledgerMatchResponse, ledgerResponse } from "./ledgerSchemas";
import type { ComptabiliteSource } from "./source";

vi.mock("next/navigation", async () => (await import("../../../test/navigation")).navigationMock());

const ACCOUNT_ID = ledgerBefore.data.account.id;

function sourceWith(overrides: Partial<ComptabiliteSource> = {}): ComptabiliteSource {
  return {
    ...createDemoComptabilite(),
    accounts: () => Promise.resolve([{ id: ACCOUNT_ID, code: "2000", label: "Créances locataires", role: "tenant_receivable", normalSide: "debit", balances: [] }]),
    ledger: () => Promise.resolve(ledgerResponse.parse(ledgerBefore)),
    matchLines: () => Promise.resolve(ledgerMatchResponse.parse(ledgerMatch)),
    unmatch: () => Promise.resolve(),
    ...overrides,
  };
}

function show(source: ComptabiliteSource) {
  return renderOrg(
    <ComptabiliteSourceProvider source={source}>
      <GrandLivrePage />
    </ComptabiliteSourceProvider>,
  );
}

function must<T>(value: T | undefined): T {
  if (value === undefined) throw new Error("Élément attendu absent.");
  return value;
}

const plain = (text: string | null | undefined): string => (text ?? "").replace(/[  ]/g, " ");

beforeEach(() => {
  resetNavigation();
});

describe("grand livre", () => {
  it("affiche chaque tiers avec ses lignes, le solde cumulé et son total", async () => {
    const ledger = vi.fn<ComptabiliteSource["ledger"]>(() => Promise.resolve(ledgerResponse.parse(ledgerBefore)));
    const { container } = show(sourceWith({ ledger }));
    const roux = await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    const rows = within(roux).getAllByRole("row");
    expect(rows).toHaveLength(5);
    expect(plain(within(must(rows[1])).getByText(/D$/).textContent)).toBe("450,00 € D");
    expect(plain(rows[4]?.textContent)).toContain("Total Anaïs Roux");
    expect(plain(rows[4]?.textContent)).toBe("Total Anaïs Roux900,00 €450,00 €450,00 € D");
    expect(within(screen.getByRole("table", { name: "Grand livre, Louis Petit" })).getByText("2026-000005")).toBeTruthy();
    expect(plain(within(screen.getByRole("region", { name: "Louis Petit" })).getByText(/Ouverture/).textContent)).toBe("Ouverture : 510,00 € D");
    expect(ledger).toHaveBeenCalledTimes(1);
    expect(ledger.mock.calls[0]?.[0]).toMatchObject({ account: ACCOUNT_ID, currency: "EUR" });
    await expectNoA11yViolations(container);
  });

  it("annonce un compte sans mouvement sans le confondre avec une erreur", async () => {
    const empty = ledgerResponse.parse({ data: { ...ledgerBefore.data, groups: [], opening_balance: { amount: 0, currency: "EUR" } } });
    show(sourceWith({ ledger: () => Promise.resolve(empty) }));
    expect(await screen.findByText("Aucune écriture sur la période")).toBeTruthy();
    expect(screen.queryByRole("alert")).toBeNull();
  });

  it("distingue une panne d’un résultat vide et propose de réessayer", async () => {
    const user = userEvent.setup();
    const ledger = vi.fn<ComptabiliteSource["ledger"]>().mockRejectedValueOnce(new OrgApiError("unavailable", "Le serveur est injoignable.")).mockResolvedValue(ledgerResponse.parse(ledgerBefore));
    show(sourceWith({ ledger }));
    expect(await screen.findByText(/non vérifiable pour le moment/)).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Réessayer" }));
    expect(await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" })).toBeTruthy();
  });

  it("ne relance pas la requête avec une période inversée", async () => {
    const user = userEvent.setup();
    const ledger = vi.fn<ComptabiliteSource["ledger"]>(() => Promise.resolve(ledgerResponse.parse(ledgerBefore)));
    show(sourceWith({ ledger }));
    await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    ledger.mockClear();
    await user.clear(screen.getByLabelText("Du"));
    await user.type(screen.getByLabelText("Du"), "2026-11-10");
    await user.clear(screen.getByLabelText("Au"));
    await user.type(screen.getByLabelText("Au"), "2026-11-02");
    expect(await screen.findByText("La date de fin précède la date de début.")).toBeTruthy();
    expect(ledger.mock.calls.some(([input]) => input.from === "2026-11-10" && input.to === "2026-11-02")).toBe(false);
  });

  it("filtre par recherche et efface les filtres", async () => {
    const user = userEvent.setup();
    show(sourceWith());
    await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    await user.type(screen.getByRole("searchbox", { name: "Rechercher dans le grand livre" }), "petit");
    expect(screen.queryByRole("table", { name: "Grand livre, Anaïs Roux" })).toBeNull();
    expect(screen.getByRole("table", { name: "Grand livre, Louis Petit" })).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Tout effacer" }));
    expect(await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" })).toBeTruthy();
  });
});

describe("lettrage", () => {
  async function select(user: ReturnType<typeof userEvent.setup>, ...names: RegExp[]) {
    const table = await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    for (const name of names) await user.click(within(table).getByRole("checkbox", { name }));
  }

  it("lettre un débit et un crédit égaux puis recharge le grand livre", async () => {
    const user = userEvent.setup();
    let lettered = false;
    const matchLines = vi.fn<ComptabiliteSource["matchLines"]>(() => {
      lettered = true;
      return Promise.resolve(ledgerMatchResponse.parse(ledgerMatch));
    });
    show(sourceWith({ matchLines, ledger: () => Promise.resolve(ledgerResponse.parse(lettered ? ledgerAfter : ledgerBefore)) }));
    await select(user, /Sélectionner 2026-000002/, /Sélectionner 2026-000003/);
    const bar = screen.getByRole("region", { name: "Sélection à lettrer" });
    expect(within(bar).getByText("Les débits égalent les crédits : vous pouvez lettrer.")).toBeTruthy();
    await user.click(within(bar).getByRole("button", { name: "Lettrer" }));
    expect(matchLines).toHaveBeenCalledWith([ledgerBefore.data.groups[0]?.lines[0]?.id, ledgerBefore.data.groups[0]?.lines[1]?.id]);
    expect(await screen.findByText("Lignes lettrées sous le code A.")).toBeTruthy();
    expect((await screen.findAllByRole("button", { name: "Délettrer le lettrage A" })).length).toBe(2);
    await waitFor(() => { expect(screen.queryByRole("region", { name: "Sélection à lettrer" })).toBeNull(); });
  });

  it("bloque le lettrage d’une sélection déséquilibrée et indique l’écart", async () => {
    const user = userEvent.setup();
    const matchLines = vi.fn<ComptabiliteSource["matchLines"]>();
    show(sourceWith({ matchLines }));
    await select(user, /Sélectionner 2026-000002/, /Sélectionner 2026-000004/);
    const bar = screen.getByRole("region", { name: "Sélection à lettrer" });
    expect(plain(within(bar).getByRole("status").textContent)).toBe("Écart de 900,00 € : les débits doivent égaler les crédits.");
    expect(within(bar).getByRole("button", { name: "Lettrer" })).toHaveProperty("disabled", true);
    expect(matchLines).not.toHaveBeenCalled();
  });

  it("affiche l’erreur du serveur quand une ligne vient d’être lettrée ailleurs", async () => {
    const user = userEvent.setup();
    const matchLines = vi.fn<ComptabiliteSource["matchLines"]>().mockRejectedValue(new OrgApiError("conflict", "Une des lignes est déjà lettrée : actualisez le grand livre.", { status: 409, code: "ledger_match_line_taken" }));
    show(sourceWith({ matchLines }));
    await select(user, /Sélectionner 2026-000002/, /Sélectionner 2026-000003/);
    await user.click(within(screen.getByRole("region", { name: "Sélection à lettrer" })).getByRole("button", { name: "Lettrer" }));
    expect(await screen.findByText("Une des lignes est déjà lettrée : actualisez le grand livre.")).toBeTruthy();
  });

  it("délettre après confirmation", async () => {
    const user = userEvent.setup();
    const unmatch = vi.fn<ComptabiliteSource["unmatch"]>(() => Promise.resolve());
    show(sourceWith({ unmatch, ledger: () => Promise.resolve(ledgerResponse.parse(ledgerAfter)) }));
    const table = await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    await user.click(must(within(table).getAllByRole("button", { name: "Délettrer le lettrage A" }).at(0)));
    expect(unmatch).not.toHaveBeenCalled();
    await user.click(await screen.findByRole("button", { name: "Délettrer" }));
    expect(unmatch).toHaveBeenCalledWith(ledgerMatch.data.id);
    expect(await screen.findByText("Lettrage A supprimé.")).toBeTruthy();
  });

  it("n’appelle pas le serveur quand on annule le délettrage", async () => {
    const user = userEvent.setup();
    const unmatch = vi.fn<ComptabiliteSource["unmatch"]>(() => Promise.resolve());
    show(sourceWith({ unmatch, ledger: () => Promise.resolve(ledgerResponse.parse(ledgerAfter)) }));
    const table = await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    await user.click(must(within(table).getAllByRole("button", { name: "Délettrer le lettrage A" }).at(0)));
    await user.click(await screen.findByRole("button", { name: "Annuler" }));
    expect(unmatch).not.toHaveBeenCalled();
    await waitFor(() => { expect(screen.queryByRole("dialog")).toBeNull(); });
  });
});
