import { describe, expect, it } from "vitest";
import { ledgerResponse } from "./ledgerSchemas";
import type { Ledger } from "./ledgerSchemas";
import { ledgerAfter, ledgerBefore } from "./ledger.fixtures";
import { balanceText, ledgerCsvRows, sideLetter } from "./ledgerView";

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

describe("export", () => {
  it("exporte les lignes filtrées avec le tiers, le solde et le lettrage", () => {
    const matched = after.groups.map((group) => ({ ...group, lines: group.lines.filter((line) => line.match !== null) }));
    const rows = ledgerCsvRows(after, matched).map((row) => row.map(plain));
    expect(rows).toEqual([
      ["Anaïs Roux", "2026-10-01", "rent", "2026-000002", "Loyer novembre", "450,00", "", "450,00 € D", "A"],
      ["Anaïs Roux", "2026-10-02", "bank", "2026-000003", "Encaissement", "", "450,00", "0,00 €", "A"],
    ]);
  });
});
