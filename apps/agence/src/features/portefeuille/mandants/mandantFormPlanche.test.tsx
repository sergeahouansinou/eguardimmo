import { screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation } from "../../../../test/navigation";
import { renderPortefeuille } from "../testing";
import { MandantFormPage } from "./MandantFormPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

beforeEach(() => {
  resetNavigation();
});

describe("nouveau mandant : repères de la planche", () => {
  it("compte les champs obligatoires remplis dans le pied du formulaire", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandantFormPage />);
    expect(await screen.findByText("0 champ obligatoire sur 5 remplis")).toBeTruthy();
    await user.type(screen.getByRole("textbox", { name: /Prénom/ }), "Claire");
    await user.type(screen.getByRole("textbox", { name: /^Nom/ }), "Vasseur");
    await user.type(screen.getByRole("textbox", { name: /E-mail/ }), "claire.vasseur@example.com");
    expect(screen.getByText("3 champs obligatoires sur 5 remplis")).toBeTruthy();
    await user.type(screen.getByRole("textbox", { name: /Titulaire du compte/ }), "   ");
    expect(screen.getByText("3 champs obligatoires sur 5 remplis")).toBeTruthy();
    await user.type(screen.getByRole("textbox", { name: /Titulaire du compte/ }), "Claire Vasseur");
    await user.type(screen.getByRole("textbox", { name: /IBAN/ }), "FR76");
    expect(screen.getByText("5 champs obligatoires sur 5 remplis")).toBeTruthy();
  });

  it("ne demande que la dénomination pour une société", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandantFormPage />);
    await user.click(await screen.findByRole("radio", { name: "Société civile" }));
    expect(screen.getByText("0 champ obligatoire sur 4 remplis")).toBeTruthy();
    await user.type(screen.getByRole("textbox", { name: /Dénomination/ }), "SCI Les Mimosas");
    expect(screen.getByText("1 champ obligatoire sur 4 remplis")).toBeTruthy();
  });

  it("marque les sections renseignées et défile jusqu'à la section choisie", async () => {
    const user = userEvent.setup();
    const scroll = vi.spyOn(Element.prototype, "scrollIntoView");
    renderPortefeuille(<MandantFormPage />);
    const nav = await screen.findByRole("navigation", { name: "Aller à une section du formulaire" });
    const buttons = Array.from(nav.querySelectorAll("button")).map((button) => button.textContent);
    expect(buttons).toEqual(["Type de mandant, renseignée", "2Identité", "3Coordonnées", "4Compte de reversement", "5Espace propriétaire", "6Pièces", "7Après l'enregistrement"]);
    await user.type(screen.getByRole("textbox", { name: /E-mail/ }), "claire.vasseur@example.com");
    expect(screen.getByRole("button", { name: "Coordonnées, renseignée" })).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Compte de reversement" }));
    expect(scroll.mock.contexts.at(-1)).toBe(document.getElementById("etape-compte"));
    expect(document.getElementById("etape-compte")?.textContent).toContain("IBAN");
    scroll.mockRestore();
  });

  it("ne simule aucun brouillon enregistré", async () => {
    renderPortefeuille(<MandantFormPage />);
    await screen.findByText("0 champ obligatoire sur 5 remplis");
    expect(screen.queryByText(/Brouillon enregistré/)).toBeNull();
  });
});
