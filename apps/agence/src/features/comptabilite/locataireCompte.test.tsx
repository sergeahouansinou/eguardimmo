import { fireEvent, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation } from "../../../test/navigation";
import { OrgApiError } from "@/features/org/errors";
import { renderOrg } from "@/features/org/testRender";
import { ComptabiliteSourceProvider } from "./ComptabiliteSourceProvider";
import { createDemoComptabilite } from "./demo";
import { ledgerBefore } from "./ledger.fixtures";
import { ledgerResponse } from "./ledgerSchemas";
import { LocataireComptePanel } from "./LocataireComptePanel";
import type { ComptabiliteSource } from "./source";
import { TenantStatementButton } from "./TenantAccountView";

vi.mock("next/navigation", async () => (await import("../../../test/navigation")).navigationMock());

const ACCOUNT_ID = ledgerBefore.data.account.id;
const ROUX = ledgerBefore.data.groups[0]?.party.id ?? "";
const account = { id: ACCOUNT_ID, code: "2000", label: "Créances locataires", role: "tenant_receivable", normalSide: "debit" as const, balances: [] };
const plain = (text: string | null | undefined): string => (text ?? "").replace(/[  ]/g, " ");

function rouxOnly() {
  const group = ledgerBefore.data.groups[0];
  if (group === undefined) throw new Error("Fixture sans groupe.");
  return ledgerResponse.parse({ data: { ...ledgerBefore.data, opening_balance: group.opening_balance, debit: group.debit, credit: group.credit, closing_balance: group.closing_balance, groups: [group] } });
}

function show(overrides: Partial<ComptabiliteSource> = {}) {
  const source: ComptabiliteSource = { ...createDemoComptabilite(), accounts: () => Promise.resolve([account]), ledger: () => Promise.resolve(rouxOnly()), ...overrides };
  return renderOrg(
    <ComptabiliteSourceProvider source={source}>
      <LocataireComptePanel partyId={ROUX} />
    </ComptabiliteSourceProvider>,
  );
}

beforeEach(() => {
  resetNavigation();
});

describe("compte et dette du locataire", () => {
  it("interroge le compte des créances pour ce seul tiers, depuis l’entrée", async () => {
    const ledger = vi.fn<ComptabiliteSource["ledger"]>(() => Promise.resolve(rouxOnly()));
    show({ ledger });
    await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    expect(ledger).toHaveBeenCalledTimes(1);
    expect(ledger.mock.calls[0]?.[0]).toMatchObject({ account: ACCOUNT_ID, currency: "EUR", from: "2000-01-01", party: ROUX });
  });

  it("affiche le solde du compte en ligne de total, sans case à cocher ni délettrage", async () => {
    show();
    const table = await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    expect(within(table).queryAllByRole("checkbox")).toHaveLength(0);
    expect(screen.queryByRole("button", { name: /Délettrer/ })).toBeNull();
    expect(within(table).getAllByRole("row")).toHaveLength(5);
    const total = within(table).getAllByRole("row").at(-1);
    expect(plain(total?.textContent)).toContain("Solde au");
    expect(plain(total?.textContent)).toContain("450,00 € D");
    expect(screen.getByRole("link", { name: "Ouvrir dans le grand livre" }).getAttribute("href")).toBe("/finances/comptabilite/grand-livre");
  });

  it("filtre par recherche et par mouvement sans changer le solde du compte", async () => {
    show();
    const table = await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    await userEvent.click(screen.getByRole("button", { name: /^Mouvement/ }));
    await userEvent.click(await screen.findByRole("checkbox", { name: "Crédits" }));
    await userEvent.keyboard("{Escape}");

    expect(screen.getByText("1 mouvement")).toBeTruthy();
    expect(within(table).getAllByRole("row")).toHaveLength(3);
    expect(plain(within(table).getAllByRole("row").at(-1)?.textContent)).toContain("450,00 € D");

    await userEvent.type(screen.getByPlaceholderText("Libellé, pièce, montant…"), "introuvable");
    expect(screen.getByText("Aucun mouvement ne correspond aux filtres.")).toBeTruthy();
  });

  it("redemande le grand livre sur la période choisie et refuse une période inversée", async () => {
    const ledger = vi.fn<ComptabiliteSource["ledger"]>(() => Promise.resolve(rouxOnly()));
    show({ ledger });
    await screen.findByRole("table", { name: "Grand livre, Anaïs Roux" });
    await userEvent.click(screen.getByRole("button", { name: /^Période/ }));
    fireEvent.change(await screen.findByLabelText("Du"), { target: { value: "2026-10-01" } });
    await waitFor(() => {
      expect(ledger.mock.calls.at(-1)?.[0]).toMatchObject({ from: "2026-10-01" });
    });

    const calls = ledger.mock.calls.length;
    fireEvent.change(await screen.findByLabelText("Au"), { target: { value: "2026-09-01" } });
    expect(await screen.findByText("Période invalide")).toBeTruthy();
    expect(ledger).toHaveBeenCalledTimes(calls);
  });

  it("exporte le relevé de compte du tiers en CSV", async () => {
    const createObjectURL = vi.fn<(blob: Blob) => string>(() => "blob:csv");
    Object.assign(URL, { createObjectURL, revokeObjectURL: vi.fn() });
    const source: ComptabiliteSource = { ...createDemoComptabilite(), accounts: () => Promise.resolve([account]), ledger: () => Promise.resolve(rouxOnly()) };
    renderOrg(
      <ComptabiliteSourceProvider source={source}>
        <TenantStatementButton partyId={ROUX} currency="EUR" />
      </ComptabiliteSourceProvider>,
    );
    const button = screen.getByRole("button", { name: "Relevé de compte" });
    await waitFor(() => {
      expect(button.hasAttribute("disabled")).toBe(false);
    });
    await userEvent.click(button);

    const blob = createObjectURL.mock.calls[0]?.[0];
    if (!blob) throw new Error("Aucun fichier exporté.");
    const lines = (await blob.text()).split(/\r?\n/).filter(Boolean);
    expect(lines[0]).toContain("Tiers;Date;Journal;Pièce;Libellé;Débit;Crédit;Solde;Lettrage");
    expect(lines).toHaveLength(4);
    expect(lines[1]).toContain("Anaïs Roux;2026-10-01;rent;2026-000002;Loyer novembre");
  });

  it("annonce un compte sans mouvement", async () => {
    show({ ledger: () => Promise.resolve(ledgerResponse.parse({ data: { ...ledgerBefore.data, groups: [] } })) });
    expect(await screen.findByText("Aucun mouvement")).toBeTruthy();
  });

  it("signale un compte inaccessible au lieu d’un compte vide", async () => {
    show({ ledger: () => Promise.reject(new OrgApiError("forbidden", "Accès refusé au grand livre.", { status: 403 })) });
    expect((await screen.findAllByText("Accès refusé")).length).toBeGreaterThan(0);
    expect(screen.queryByText("Aucun mouvement")).toBeNull();
  });

  it("signale un plan comptable sans compte de créances locataires", async () => {
    const ledger = vi.fn<ComptabiliteSource["ledger"]>();
    show({ accounts: () => Promise.resolve([{ ...account, role: "bank" }]), ledger });
    expect(await screen.findByText("Aucun compte locataire")).toBeTruthy();
    expect(ledger).not.toHaveBeenCalled();
  });
});
