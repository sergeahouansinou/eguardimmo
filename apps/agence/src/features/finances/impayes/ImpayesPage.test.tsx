import { screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../../test/axe";
import { resetNavigation } from "../../../../test/navigation";
import { renderScreen } from "../../../../test/render";
import { ImpayesPage } from "./ImpayesPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

beforeEach(() => {
  resetNavigation();
});

const plain = (value: string | null): string => (value ?? "").replace(/[  ]/g, " ").replace(/\s+/g, " ").trim();

async function show() {
  const view = renderScreen(<ImpayesPage />);
  await screen.findByRole("rowheader", { name: /Louis Petit/ });
  return view;
}

const tenants = () =>
  screen
    .getAllByRole("rowheader")
    .map((cell) => plain(cell.textContent))
    .map((text) => ["Louis Petit", "Anaïs Roux", "Sarah Mensah"].find((name) => text.startsWith(name)));

describe("page des impayés, mode démonstration", () => {
  it("renvoie vers la balance âgée", async () => {
    await show();

    expect(screen.getByRole("link", { name: "Balance âgée" }).getAttribute("href")).toBe("/finances/impayes/balance-agee");
  });

  it.each([
    ["Moins de 10 jours", ["Sarah Mensah"]],
    ["10 à 20 jours", ["Anaïs Roux"]],
    ["Plus de 20 jours", ["Louis Petit"]],
    ["Toutes les anciennetés", ["Louis Petit", "Anaïs Roux", "Sarah Mensah"]],
  ])("filtre par ancienneté : %s", async (option, expected) => {
    const user = userEvent.setup();
    await show();

    await user.click(screen.getByRole("combobox", { name: /^Ancienneté/ }));
    await user.click(await screen.findByRole("option", { name: option }));

    expect(tenants()).toEqual(expected);
  });

  it("annonce le nombre de dossiers sélectionnés et leur total, puis se referme", async () => {
    const user = userEvent.setup();
    const { container } = await show();
    expect(screen.queryByRole("status")).toBeNull();

    await user.click(screen.getByRole("checkbox", { name: /Sélectionner Louis Petit/ }));
    await user.click(screen.getByRole("checkbox", { name: /Sélectionner Anaïs Roux/ }));

    const bar = screen.getByRole("status");
    expect(plain(bar.textContent)).toContain("2 sélectionnés · Total sélectionné : 960,00 €");
    await expectNoA11yViolations(container);

    await user.click(within(bar).getByRole("button", { name: "Désélectionner" }));
    expect(screen.queryByRole("status")).toBeNull();
    expect(screen.getByRole<HTMLInputElement>("checkbox", { name: /Sélectionner Louis Petit/ }).checked).toBe(false);
  });

  it("accorde « sélectionné » au singulier", async () => {
    const user = userEvent.setup();
    await show();

    await user.click(screen.getByRole("checkbox", { name: /Sélectionner Sarah Mensah/ }));

    expect(plain(screen.getByRole("status").textContent)).toContain("1 sélectionné · Total sélectionné : 300,00 €");
  });
});
