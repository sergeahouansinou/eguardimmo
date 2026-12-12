import { screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation } from "../../../../test/navigation";
import { renderPortefeuille } from "../testing";
import { MandatFormPage } from "./MandatFormPage";
import { MandatTerminationPage } from "./MandatTerminationPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

beforeEach(() => {
  resetNavigation();
});

describe("nouveau mandat : repères de la planche", () => {
  it("compte les champs obligatoires remplis", async () => {
    const user = userEvent.setup();
    resetNavigation("mandant=marc-chevalier");
    renderPortefeuille(<MandatFormPage />);
    expect(await screen.findByText("2 champs obligatoires sur 5 remplis")).toBeTruthy();
    await user.type(screen.getByRole("textbox", { name: /Nom du lot/ }), "Apt 8");
    await user.type(screen.getByRole("textbox", { name: /^Type/ }), "T3");
    await user.type(screen.getByRole("textbox", { name: /Surface/ }), "40");
    await user.type(screen.getByRole("textbox", { name: /Adresse/ }), "40 rue de Brest");
    await user.type(screen.getByRole("textbox", { name: /Code postal/ }), "69002");
    expect(screen.getByText("2 champs obligatoires sur 5 remplis")).toBeTruthy();
    await user.type(screen.getByRole("textbox", { name: /Ville/ }), "Lyon");
    expect(screen.getByText("3 champs obligatoires sur 5 remplis")).toBeTruthy();
    await user.type(screen.getByLabelText(/Prise d'effet/), "2026-12-01");
    await user.type(screen.getByLabelText(/Échéance/), "2029-11-30");
    expect(screen.getByText("5 champs obligatoires sur 5 remplis")).toBeTruthy();
  });

  it("liste les sections de la planche et marque celles qui sont renseignées", async () => {
    const user = userEvent.setup();
    const scroll = vi.spyOn(Element.prototype, "scrollIntoView");
    renderPortefeuille(<MandatFormPage />);
    const nav = await screen.findByRole("navigation", { name: "Aller à une section du formulaire" });
    expect(Array.from(nav.querySelectorAll("button")).map((button) => button.textContent)).toEqual([
      "1Mandant et biens",
      "Honoraires et reversement, renseignée",
      "3Durée",
      "4Mandat signé",
      "5Récapitulatif",
      "6Contrôles",
    ]);
    await user.click(screen.getByRole("button", { name: "Durée" }));
    expect(scroll.mock.contexts.at(-1)).toBe(document.getElementById("etape-duree"));
    scroll.mockRestore();
  });

  it("ne simule aucun brouillon enregistré", async () => {
    renderPortefeuille(<MandatFormPage />);
    await screen.findByText(/champ obligatoire sur 5 remplis/);
    expect(screen.queryByText(/Brouillon enregistré à/)).toBeNull();
  });
});

describe("fin de mandat : repères de la planche", () => {
  it("compte le motif et la date d'effet", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandatTerminationPage id="m-2025-0142" />);
    expect(await screen.findByText("1 champ obligatoire sur 2 remplis")).toBeTruthy();
    await user.type(screen.getByLabelText(/Date d'effet/), "2027-03-31");
    expect(screen.getByText("2 champs obligatoires sur 2 remplis")).toBeTruthy();
  });

  it("propose les quatre sections et nomme le reversement du mois", async () => {
    const user = userEvent.setup();
    const scroll = vi.spyOn(Element.prototype, "scrollIntoView");
    renderPortefeuille(<MandatTerminationPage id="m-2025-0142" />);
    const nav = await screen.findByRole("navigation", { name: "Aller à une section du formulaire" });
    expect(Array.from(nav.querySelectorAll("button")).map((button) => button.textContent)).toEqual(["1Fin du mandat", "2À faire avant la date d'effet", "3Conséquences", "4Documents générés"]);
    expect(screen.getByText(/Reversement de novembre : .* le 05\/12\/2026\./)).toBeTruthy();
    await user.click(screen.getByRole("button", { name: "Documents générés" }));
    expect(scroll.mock.contexts.at(-1)).toBe(document.getElementById("etape-documents"));
    scroll.mockRestore();
  });
});
