import { screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../../test/axe";
import { resetNavigation } from "../../../../test/navigation";
import { renderScreen } from "../../../../test/render";
import { AMOUNT_BRACKETS, inAmountBracket } from "./amountFilter";
import { EncaissementsPage } from "./EncaissementsPage";
import { PaymentFormPage } from "./PaymentFormPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

beforeEach(() => {
  resetNavigation();
});

describe("Encaissements : import et filtre Montant", () => {
  it("propose d'importer un relevé vers la page d'import existante", async () => {
    renderScreen(<EncaissementsPage />);
    const link = await screen.findByRole("link", { name: "Importer un relevé" });
    expect(link.getAttribute("href")).toBe("/finances/banque/import");
  });

  it("filtre les encaissements par tranche de montant", async () => {
    const user = userEvent.setup();
    renderScreen(<EncaissementsPage />);
    await screen.findByRole("rowheader", { name: /Hugo Perrin/ });

    await user.click(screen.getByRole("combobox", { name: /Montant/ }));
    await user.click(await screen.findByRole("option", { name: "1 000 € et plus" }));
    expect(screen.getByRole("rowheader", { name: /Olivier Blanc/ })).toBeTruthy();
    expect(screen.queryByRole("rowheader", { name: /Hugo Perrin/ })).toBeNull();

    await user.click(screen.getByRole("combobox", { name: /Montant/ }));
    await user.click(await screen.findByRole("option", { name: "Moins de 500 €" }));
    expect(await screen.findByText("Aucun paiement ne correspond à ces filtres.")).toBeTruthy();
  });

  it("borne les tranches en intervalle semi-ouvert", () => {
    expect(AMOUNT_BRACKETS.map((bracket) => bracket.value)).toEqual(["tous", "moins_500", "500_1000", "plus_1000"]);
    expect(inAmountBracket(49_999, "moins_500")).toBe(true);
    expect(inAmountBracket(50_000, "moins_500")).toBe(false);
    expect(inAmountBracket(50_000, "500_1000")).toBe(true);
    expect(inAmountBracket(100_000, "500_1000")).toBe(false);
    expect(inAmountBracket(100_000, "plus_1000")).toBe(true);
    expect(inAmountBracket(1, "tous")).toBe(true);
  });
});

describe("Saisie d'un paiement : remplir plus vite et compteur", () => {
  it("liste les raccourcis vers les pages existantes", async () => {
    const user = userEvent.setup();
    const { container } = renderScreen(<PaymentFormPage />);
    await user.click(await screen.findByRole("button", { name: /Remplir plus vite/ }));
    const menu = await screen.findByRole("menu");
    expect(within(menu).getByRole("menuitem", { name: "Importer un relevé bancaire" }).getAttribute("href")).toBe("/finances/banque/import");
    expect(within(menu).getByRole("menuitem", { name: "Pointage bancaire" }).getAttribute("href")).toBe("/finances/banque");
    expect(within(menu).queryByRole("menuitem", { name: /Scanner/ })).toBeNull();
    await expectNoA11yViolations(container);
  });

  it("compte les champs obligatoires remplis", async () => {
    const user = userEvent.setup();
    renderScreen(<PaymentFormPage />);
    expect(await screen.findByText("1 champ obligatoire sur 3 remplis")).toBeTruthy();

    await user.click(screen.getByRole("combobox", { name: /Locataire/ }));
    await user.click((await screen.findAllByRole("option"))[0] ?? document.body);
    expect(await screen.findByText("3 champs obligatoires sur 3 remplis")).toBeTruthy();
  });
});
