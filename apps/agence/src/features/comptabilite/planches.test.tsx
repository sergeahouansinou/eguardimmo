import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation } from "../../../test/navigation";
import { renderOrg } from "@/features/org/testRender";
import { downloadCsv } from "@/lib/csv";
import { ACCOUNTS_PAGE_SIZE, NO_ACCOUNT_FILTERS, accountsCsvRows, filterAccounts, groupByClass, trackedBalances } from "./accountsView";
import { AccountsPage } from "./AccountsPage";
import { ComptabiliteSourceProvider } from "./ComptabiliteSourceProvider";
import { createDemoComptabilite } from "./demo";
import { EntriesPage } from "./EntriesPage";
import { entriesCsvRows, filterEntries } from "./entriesView";
import { GrandLivrePage } from "./GrandLivrePage";
import { ledgerBefore } from "./ledger.fixtures";
import { ledgerResponse } from "./ledgerSchemas";
import { accountSchema } from "./schemas";
import type { Account } from "./schemas";
import type { ComptabiliteSource } from "./source";
import { StatementPage } from "./StatementPage";
import { periodPresets } from "./statementForm";
import { statementCsvRows, statementTotals } from "./statementView";

vi.mock("next/navigation", async () => (await import("../../../test/navigation")).navigationMock());
vi.mock("@/lib/csv", async (importOriginal) => ({ ...(await importOriginal<typeof import("@/lib/csv")>()), downloadCsv: vi.fn() }));

const plain = (text: string | null | undefined): string => (text ?? "").replace(/[  ]/g, " ");

function withSource(ui: React.ReactElement, source: ComptabiliteSource = createDemoComptabilite()) {
  return renderOrg(<ComptabiliteSourceProvider source={source}>{ui}</ComptabiliteSourceProvider>);
}

function lastCsv(): { filename: string; lines: string[] } {
  const call = vi.mocked(downloadCsv).mock.calls.at(-1);
  if (call === undefined) throw new Error("Aucun export CSV déclenché.");
  return { filename: call[0], lines: call[1].split("\r\n") };
}

function apiAccount(code: string, label: string, role: string, normalSide: "debit" | "credit", amounts: readonly number[]): Account {
  return accountSchema.parse({ id: `compte-${code}`, code, label, role, normal_side: normalSide, balances: amounts.map((amount) => ({ amount, currency: "EUR" })) });
}

async function demoAccounts(): Promise<Account[]> {
  return createDemoComptabilite().accounts();
}

beforeEach(() => {
  resetNavigation();
  vi.mocked(downloadCsv).mockClear();
});

describe("plan comptable, calculs", () => {
  it("filtre par recherche, classe et sens du solde", async () => {
    const accounts = await demoAccounts();
    const codes = (filters: Partial<typeof NO_ACCOUNT_FILTERS>) => filterAccounts(accounts, { ...NO_ACCOUNT_FILTERS, ...filters }).map((account) => account.code);
    expect(codes({})).toEqual(["1000", "1010", "2000", "3000", "3010", "3020", "3200", "4200"]);
    expect(codes({ query: "honorai" })).toEqual(["4200"]);
    expect(codes({ query: "3010" })).toEqual(["3010"]);
    expect(codes({ classKey: "3" })).toEqual(["3000", "3010", "3020", "3200"]);
    expect(codes({ balance: "debit" })).toEqual(["1010", "2000", "3000"]);
    expect(codes({ balance: "credit" })).toEqual(["3010", "3020", "3200", "4200"]);
    expect(codes({ balance: "none" })).toEqual(["1000"]);
  });

  it("regroupe par classe dans l’ordre des numéros", async () => {
    const groups = groupByClass(await demoAccounts());
    expect(groups.map((group) => [group.key, group.label, group.accounts.length])).toEqual([
      ["1", "Classe 1, trésorerie", 2],
      ["2", "Classe 2, comptes de tiers", 1],
      ["3", "Classe 3, dettes", 4],
      ["4", "Classe 4, produits", 1],
    ]);
  });

  it("exporte une ligne par solde, au sens normal du compte", async () => {
    const rows = accountsCsvRows(await demoAccounts());
    expect(rows).toContainEqual(["2000", "Créances locataires", "EUR", "450,00", "D"]);
    expect(rows).toContainEqual(["3000", "Dettes envers les propriétaires et mandants", "EUR", "652,80", "D"]);
    expect(rows).toContainEqual(["1000", "Banque", "", "", ""]);
  });

  it("ne suit que les comptes dont le solde existe dans la devise choisie", () => {
    const accounts = [apiAccount("2000", "Créances locataires", "tenant_receivable", "debit", [126000]), apiAccount("3000", "Dettes mandants", "owner_payable", "credit", [1110400]), apiAccount("1010", "Banque tiers", "trust_bank", "debit", [])];
    expect(trackedBalances(accounts, "EUR").map((item) => [item.label, item.value.amount, item.normalSide])).toEqual([
      ["Dettes locataires", 126000, "debit"],
      ["Dû aux mandants", 1110400, "credit"],
    ]);
    expect(trackedBalances(accounts, "XOF")).toEqual([]);
  });
});

describe("plan comptable, écran", () => {
  it("annonce les colonnes de la planche, la date du solde et le sens D ou C", async () => {
    withSource(<AccountsPage />);
    const table = await screen.findByRole("table", { name: "Plan comptable, Classe 1, trésorerie" });
    expect(within(table).getAllByRole("columnheader").map((header) => header.textContent)).toEqual(["Compte", "Intitulé", "Nature", "Solde au 13/11/2026"]);
    const dettes = within(await screen.findByRole("table", { name: "Plan comptable, Classe 3, dettes" })).getByRole("row", { name: /Dettes envers les propriétaires/ });
    expect(plain(dettes.textContent)).toContain("652,80 € D");
    expect(screen.getByText("8 comptes")).toBeTruthy();
  });

  it("filtre par recherche, par classe et par solde puis efface", async () => {
    const user = userEvent.setup();
    withSource(<AccountsPage />);
    await screen.findByRole("table", { name: "Plan comptable, Classe 4, produits" });
    await user.type(screen.getByRole("searchbox", { name: "Rechercher un compte" }), "honorai");
    expect(screen.queryByRole("table", { name: "Plan comptable, Classe 2, comptes de tiers" })).toBeNull();
    expect(screen.getByText("1 compte")).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Tout effacer" }));
    expect(await screen.findByRole("table", { name: "Plan comptable, Classe 2, comptes de tiers" })).toBeTruthy();

    await user.click(screen.getByRole("combobox", { name: /Classe/ }));
    await user.click(await screen.findByRole("option", { name: "Classe 3, dettes" }));
    expect(screen.queryByRole("table", { name: "Plan comptable, Classe 4, produits" })).toBeNull();
    expect(screen.getByText("4 comptes")).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Tout effacer" }));

    await user.click(screen.getByRole("combobox", { name: /Solde/ }));
    await user.click(await screen.findByRole("option", { name: "Sans solde" }));
    expect(screen.getByRole("table", { name: "Plan comptable, Classe 1, trésorerie" })).toBeTruthy();
    expect(screen.getByText("1 compte")).toBeTruthy();
  });

  it("annonce l’absence de résultat pour une recherche sans compte", async () => {
    const user = userEvent.setup();
    withSource(<AccountsPage />);
    await screen.findByRole("table", { name: "Plan comptable, Classe 4, produits" });
    await user.type(screen.getByRole("searchbox", { name: "Rechercher un compte" }), "zzz");
    expect(await screen.findByText("Aucun compte ne correspond")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Exporter" })).toHaveProperty("disabled", true);
  });

  it("exporte en CSV les comptes filtrés", async () => {
    const user = userEvent.setup();
    withSource(<AccountsPage />);
    await screen.findByRole("table", { name: "Plan comptable, Classe 4, produits" });
    await user.type(screen.getByRole("searchbox", { name: "Rechercher un compte" }), "créances");
    await user.click(screen.getByRole("button", { name: "Exporter" }));
    expect(lastCsv()).toEqual({ filename: "plan-comptable-2026-11-13.csv", lines: ["Compte;Intitulé;Devise;Solde;Sens", "2000;Créances locataires;EUR;450,00;D"] });
  });

  it("pagine au-delà de 25 comptes", async () => {
    const user = userEvent.setup();
    const many = Array.from({ length: ACCOUNTS_PAGE_SIZE + 5 }, (_, index) => apiAccount(String(5000 + index), `Compte ${String(index)}`, `role_${String(index)}`, "debit", [100]));
    withSource(<AccountsPage />, { ...createDemoComptabilite(), accounts: () => Promise.resolve(many) });
    await screen.findByRole("table", { name: "Plan comptable, Classe 5, charges" });
    expect(screen.getByText("1 à 25 sur 30")).toBeTruthy();
    expect(screen.queryByText("Compte 29")).toBeNull();
    await user.click(screen.getByRole("button", { name: "Suivant" }));
    expect(screen.getByText("26 à 30 sur 30")).toBeTruthy();
    expect(screen.getByText("Compte 29")).toBeTruthy();
  });
});

describe("écritures, recherche et export", () => {
  it("filtre et exporte les écritures chargées", async () => {
    const entries = (await createDemoComptabilite().entries({}, null)).items;
    expect(filterEntries(entries, "").length).toBe(entries.length);
    const fees = filterEntries(entries, "honoraires");
    expect(fees.length).toBeGreaterThan(0);
    expect(fees.every((entry) => entry.label.toLowerCase().includes("honoraires") || entry.journal === "fees")).toBe(true);
    expect(entriesCsvRows(fees)[0]).toEqual(["2026-11-04", "Honoraires", "2026-000026", "Honoraires de gestion 2026-11, Julie Marchand (B-2025-009)", "Règlement d’honoraires", "3", ""]);
  });

  it("annonce les colonnes, filtre par recherche et garde l’accès à la suite", async () => {
    const user = userEvent.setup();
    withSource(<EntriesPage />);
    const table = await screen.findByRole("table", { name: "Écritures du grand livre" });
    expect(within(table).getAllByRole("columnheader").map((header) => header.textContent)).toEqual(["Date", "Journal", "Pièce", "Libellé", "Origine", "Lignes", "Correction"]);
    expect(screen.getByText("15 écritures")).toBeTruthy();
    await user.type(screen.getByRole("searchbox", { name: "Rechercher dans les écritures chargées" }), "marchand");
    const shown = within(screen.getByRole("table", { name: "Écritures du grand livre" })).getAllByRole("row").length - 1;
    expect(shown).toBeGreaterThan(0);
    expect(shown).toBeLessThan(15);
    expect(screen.getByText(`${String(shown)} écritures sur 15 chargées`)).toBeTruthy();
    await user.clear(screen.getByRole("searchbox", { name: "Rechercher dans les écritures chargées" }));
    await user.type(screen.getByRole("searchbox", { name: "Rechercher dans les écritures chargées" }), "zzz");
    expect(await screen.findByText("Aucune écriture ne correspond à la recherche")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Afficher plus d’écritures" })).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Effacer la recherche" }));
    expect(await screen.findByText("15 écritures")).toBeTruthy();
  });

  it("exporte en CSV les écritures affichées", async () => {
    const user = userEvent.setup();
    withSource(<EntriesPage />);
    await screen.findByRole("table", { name: "Écritures du grand livre" });
    await user.type(screen.getByRole("searchbox", { name: "Rechercher dans les écritures chargées" }), "2026-000026");
    await user.click(screen.getByRole("button", { name: "Exporter" }));
    expect(lastCsv()).toEqual({
      filename: "ecritures.csv",
      lines: ["Date;Journal;Pièce;Libellé;Origine;Lignes;Correction", "2026-11-04;Honoraires;2026-000026;Honoraires de gestion 2026-11, Julie Marchand (B-2025-009);Règlement d’honoraires;3;"],
    });
  });
});

describe("grand livre, liens et soldes suivis", () => {
  const ACCOUNT_ID = ledgerBefore.data.account.id;

  function show(accounts: Account[]) {
    return withSource(<GrandLivrePage />, { ...createDemoComptabilite(), accounts: () => Promise.resolve(accounts), ledger: () => Promise.resolve(ledgerResponse.parse(ledgerBefore)) });
  }

  it("renvoie vers la balance âgée et le plan comptable", async () => {
    show([]);
    expect((await screen.findByRole("link", { name: "Balance âgée" })).getAttribute("href")).toBe("/finances/impayes/balance-agee");
    expect(screen.getByRole("link", { name: "Plan comptable" }).getAttribute("href")).toBe("/finances/comptabilite");
  });

  it("affiche les soldes des comptes de tiers déjà chargés", async () => {
    show([
      { ...apiAccount("2000", "Créances locataires", "tenant_receivable", "debit", [126000]), id: ACCOUNT_ID },
      apiAccount("3000", "Dettes mandants", "owner_payable", "credit", [1110400]),
      apiAccount("1010", "Banque tiers", "trust_bank", "debit", [2431840]),
    ]);
    expect(plain((await screen.findByRole("region", { name: "Dettes locataires" })).textContent)).toBe("Dettes locataires1 260,00 € Dcréances sur les locataires, compte 2000");
    expect(plain(screen.getByRole("region", { name: "Dû aux mandants" }).textContent)).toContain("11 104,00 € C");
    expect(plain(screen.getByRole("region", { name: "Banque mandants" }).textContent)).toContain("24 318,40 € D");
  });

  it("n’affiche aucun solde suivi quand les comptes n’en ont pas", async () => {
    show([{ ...apiAccount("2000", "Créances locataires", "tenant_receivable", "debit", []), id: ACCOUNT_ID }]);
    await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    expect(screen.queryByRole("region", { name: "Dettes locataires" })).toBeNull();
  });
});

describe("relevé de compte", () => {
  async function showStatement(user: ReturnType<typeof userEvent.setup>, source: ComptabiliteSource = createDemoComptabilite()) {
    withSource(<StatementPage />, source);
    await user.click(await screen.findByRole("combobox", { name: /Bail/ }));
    await user.click(await screen.findByRole("option", { name: /Anaïs Roux/ }));
    await user.click(screen.getByRole("button", { name: "Afficher le relevé" }));
    return screen.findByRole("table", { name: "Mouvements du compte locataire" });
  }

  it("calcule les périodes prédéfinies à partir de la date du jour", () => {
    expect(periodPresets("2026-11-13").map((preset) => [preset.label, preset.from, preset.to])).toEqual([
      ["Ce mois-ci", "2026-11-01", "2026-11-13"],
      ["3 derniers mois", "2026-09-01", "2026-11-13"],
      ["12 derniers mois", "2025-12-01", "2026-11-13"],
      ["Année en cours", "2026-01-01", "2026-11-13"],
    ]);
  });

  it("applique une période prédéfinie aux dates du formulaire", async () => {
    const user = userEvent.setup();
    withSource(<StatementPage />);
    const group = await screen.findByRole("group", { name: "Périodes prédéfinies" });
    expect(within(group).getByRole("button", { name: "3 derniers mois" }).getAttribute("aria-pressed")).toBe("true");
    await user.click(within(group).getByRole("button", { name: "Année en cours" }));
    expect(screen.getByLabelText("Du")).toHaveProperty("value", "2026-01-01");
    expect(screen.getByLabelText("Au")).toHaveProperty("value", "2026-11-13");
    expect(within(group).getByRole("button", { name: "Année en cours" }).getAttribute("aria-pressed")).toBe("true");
    await user.click(within(group).getByRole("button", { name: "Ce mois-ci" }));
    expect(screen.getByLabelText("Du")).toHaveProperty("value", "2026-11-01");
  });

  it("résume le total appelé, le total réglé et le taux, avec la date du solde", async () => {
    const user = userEvent.setup();
    const table = await showStatement(user);
    expect(plain(screen.getByRole("region", { name: "Total appelé" }).textContent)).toBe("Total appelé1 350,00 €débits de la période");
    expect(plain(screen.getByRole("region", { name: "Total réglé" }).textContent)).toBe("Total réglé900,00 €67 % des sommes appelées");
    expect(plain(screen.getByRole("region", { name: "Solde" }).textContent)).toBe("Solde+450,00 €à jour au 13/11/2026");
    const footer = within(table).getByRole("row", { name: /Solde au 13\/11\/2026/ });
    expect(plain(footer.textContent)).toBe("Solde au 13/11/2026" + "1 350,00 €900,00 €+450,00 €");
  });

  it("exporte le relevé en CSV une fois affiché", async () => {
    const user = userEvent.setup();
    withSource(<StatementPage />);
    expect(await screen.findByRole("button", { name: "Excel (CSV)" })).toHaveProperty("disabled", true);
    await user.click(await screen.findByRole("combobox", { name: /Bail/ }));
    await user.click(await screen.findByRole("option", { name: /Anaïs Roux/ }));
    await user.click(screen.getByRole("button", { name: "Afficher le relevé" }));
    await screen.findByRole("table", { name: "Mouvements du compte locataire" });
    await user.click(screen.getByRole("button", { name: "Excel (CSV)" }));
    const { filename, lines } = lastCsv();
    expect(filename).toBe("releve-B-2026-007-2026-09-01-2026-11-13.csv");
    expect(lines).toHaveLength(6);
    expect(lines[0]).toBe("Date;Journal;Pièce;Libellé;Débit;Crédit;Solde");
    expect(lines[1]).toBe("2026-09-01;Loyers;2026-000003;Appel de loyer 2026-09, Anaïs Roux (B-2026-007);450,00;;450,00");
    expect(lines[2]).toBe("2026-09-02;Banque;2026-000005;Paiement du loyer 2026-09, Anaïs Roux (B-2026-007);;450,00;0,00");
  });

  it("pagine un relevé de plus de 25 mouvements et garde le total complet", async () => {
    const user = userEvent.setup();
    const base = createDemoComptabilite();
    const statement = await base.statement({ lease: "b-2026-007", currency: "EUR", from: "2026-09-01", to: "2026-11-13" });
    const line = statement.lines[0];
    if (line === undefined) throw new Error("Relevé de démonstration vide.");
    const lines = Array.from({ length: 30 }, (_, index) => ({ ...line, entryId: `e-${String(index)}`, reference: `R-${String(index)}` }));
    const table = await showStatement(user, { ...base, statement: () => Promise.resolve({ ...statement, lines }) });
    expect(screen.getByText("1 à 25 sur 30")).toBeTruthy();
    expect(within(table).getAllByRole("row")).toHaveLength(27);
    expect(plain(screen.getByRole("region", { name: "Total appelé" }).textContent)).toContain("13 500,00 €");
    await user.click(screen.getByRole("button", { name: "Suivant" }));
    await waitFor(() => { expect(screen.getByText("26 à 30 sur 30")).toBeTruthy(); });
    expect(within(screen.getByRole("table", { name: "Mouvements du compte locataire" })).getAllByRole("row")).toHaveLength(7);
  });

  it("calcule le taux sans appel", async () => {
    const statement = await createDemoComptabilite().statement({ lease: "b-2024-018", currency: "EUR", from: "2025-01-01", to: "2025-01-31" });
    expect(statementTotals(statement)).toEqual({ called: 0, paid: 0, rate: null });
    expect(statementCsvRows(statement)).toEqual([]);
  });
});
