import { describe, expect, it } from "vitest";
import { ledgerResponse } from "./ledgerSchemas";
import type { Ledger } from "./ledgerSchemas";
import { ledgerAfter, ledgerBefore } from "./ledger.fixtures";
import { NO_FILTERS, balanceText, filterLedger, ledgerCsvRows, pageGroups, sideLetter, summarizeSelection, totalLines } from "./ledgerView";

const before: Ledger = ledgerResponse.parse(ledgerBefore);
const after: Ledger = ledgerResponse.parse(ledgerAfter);
const eur = (amount: number) => ({ amount, currency: "EUR" });
const plain = (text: string): string => text.replace(/[\u00a0\u202f]/g, " ");

describe("lecture du grand livre", () => {
  it("transforme la réponse du serveur", () => {
    expect(before.account).toEqual({ id: before.account.id, code: "2000", label: "Créances locataires", role: "tenant_receivable", normalSide: "debit" });
    expect(before.groups.map((group) => group.party?.name)).toEqual(["Anaïs Roux", "Louis Petit"]);
    expect(before.groups[0]?.lines.map((line) => line.balance.amount)).toEqual([45000, 0, 45000]);
    expect(after.groups[0]?.lines.map((line) => line.match?.code ?? null)).toEqual(["A", "A", null]);
  });

  it("refuse une réponse dont le côté normal est inconnu", () => {
    const broken = { data: { ...ledgerBefore.data, account: { ...ledgerBefore.data.account, normal_side: "gauche" } } };
    expect(ledgerResponse.safeParse(broken).success).toBe(false);
  });
});

describe("soldes et sens", () => {
  it("affiche D ou C selon le côté normal du compte", () => {
    expect(sideLetter(eur(45000), "debit")).toBe("D");
    expect(sideLetter(eur(-45000), "debit")).toBe("C");
    expect(sideLetter(eur(45000), "credit")).toBe("C");
    expect(sideLetter(eur(-45000), "credit")).toBe("D");
    expect(sideLetter(eur(0), "debit")).toBe("");
    expect(plain(balanceText(eur(45000), "debit"))).toBe("450,00 € D");
    expect(plain(balanceText(eur(-45000), "debit"))).toBe("450,00 € C");
    expect(plain(balanceText(eur(0), "debit"))).toBe("0,00 €");
  });
});

describe("filtres", () => {
  it("ne garde que les lignes non lettrées ou lettrées", () => {
    expect(filterLedger(after, { ...NO_FILTERS, lettering: "open" }).map((group) => group.lines.length)).toEqual([1, 1]);
    expect(filterLedger(after, { ...NO_FILTERS, lettering: "matched" }).map((group) => group.lines.length)).toEqual([2]);
  });

  it("cherche dans le tiers, la pièce, le libellé et les montants sans tenir compte des accents", () => {
    expect(filterLedger(before, { ...NO_FILTERS, query: "anais" }).map((group) => group.party?.name)).toEqual(["Anaïs Roux"]);
    expect(filterLedger(before, { ...NO_FILTERS, query: "2026-000002" }).flatMap((group) => group.lines).map((line) => line.reference)).toEqual(["2026-000002"]);
    expect(filterLedger(before, { ...NO_FILTERS, query: "510,00" }).map((group) => group.party?.name)).toEqual(["Louis Petit"]);
    expect(filterLedger(before, { ...NO_FILTERS, query: "introuvable" })).toEqual([]);
  });

  it("filtre par journal", () => {
    expect(filterLedger(before, { ...NO_FILTERS, journal: "bank" }).flatMap((group) => group.lines)).toHaveLength(1);
    expect(filterLedger(before, { ...NO_FILTERS, journal: "fees" })).toEqual([]);
  });

  it("ne garde que les tiers avec un solde", () => {
    const settled: Ledger = { ...before, groups: before.groups.map((group, index) => (index === 0 ? { ...group, closing: eur(0) } : group)) };
    expect(filterLedger(settled, { ...NO_FILTERS, withBalanceOnly: true }).map((group) => group.party?.name)).toEqual(["Louis Petit"]);
  });
});

describe("pagination par lignes", () => {
  it("découpe les groupes et n’affiche le total que sur la page où le groupe finit", () => {
    const groups = filterLedger(before, NO_FILTERS);
    expect(totalLines(groups)).toBe(4);
    const first = pageGroups(groups, 1, 2);
    expect(first.map((entry) => [entry.group.party?.name, entry.lines.length, entry.complete])).toEqual([["Anaïs Roux", 2, false]]);
    const second = pageGroups(groups, 2, 2);
    expect(second.map((entry) => [entry.group.party?.name, entry.lines.length, entry.complete])).toEqual([
      ["Anaïs Roux", 1, true],
      ["Louis Petit", 1, true],
    ]);
    expect(pageGroups(groups, 3, 2)).toEqual([]);
    expect(pageGroups(groups, 1, 3).map((entry) => [entry.group.party?.name, entry.lines.length, entry.complete])).toEqual([["Anaïs Roux", 3, true]]);
    expect(pageGroups(groups, 2, 3).map((entry) => [entry.group.party?.name, entry.lines.length, entry.complete])).toEqual([["Louis Petit", 1, true]]);
  });
});

describe("sélection à lettrer", () => {
  const [debit, credit, nextDebit] = before.groups[0]?.lines ?? [];
  const petit = before.groups[1]?.lines[0];

  it("autorise un débit et un crédit égaux du même tiers", () => {
    const summary = summarizeSelection(before, new Set([debit?.id ?? "", credit?.id ?? ""]));
    expect(summary).toMatchObject({ count: 2, debit: 45000, credit: 45000, sameParty: true, alreadyMatched: false, canMatch: true });
  });

  it("refuse une sélection déséquilibrée, mixte, trop courte ou déjà lettrée", () => {
    expect(summarizeSelection(before, new Set([debit?.id ?? "", nextDebit?.id ?? ""])).canMatch).toBe(false);
    expect(summarizeSelection(before, new Set([credit?.id ?? "", petit?.id ?? ""])).sameParty).toBe(false);
    expect(summarizeSelection(before, new Set([debit?.id ?? ""])).canMatch).toBe(false);
    const matched = after.groups[0]?.lines[0];
    const summary = summarizeSelection(after, new Set([matched?.id ?? "", after.groups[0]?.lines[1]?.id ?? ""]));
    expect(summary.alreadyMatched).toBe(true);
    expect(summary.canMatch).toBe(false);
  });
});

describe("export", () => {
  it("exporte les lignes filtrées avec le tiers, le solde et le lettrage", () => {
    const rows = ledgerCsvRows(after, filterLedger(after, { ...NO_FILTERS, lettering: "matched" })).map((row) => row.map(plain));
    expect(rows).toEqual([
      ["Anaïs Roux", "2026-10-01", "rent", "2026-000002", "Loyer novembre", "450,00", "", "450,00 € D", "A"],
      ["Anaïs Roux", "2026-10-02", "bank", "2026-000003", "Encaissement", "", "450,00", "0,00 €", "A"],
    ]);
  });
});
