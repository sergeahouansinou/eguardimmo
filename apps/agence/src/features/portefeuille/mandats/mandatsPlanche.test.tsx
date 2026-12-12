import { screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation } from "../../../../test/navigation";
import { createDemoData } from "../demo";
import { createDemoSource } from "../source";
import { pickOption, renderPortefeuille } from "../testing";
import { MandatDetailPage } from "./MandatDetailPage";
import { MandatsPage } from "./MandatsPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

beforeEach(() => {
  resetNavigation();
});

function numbers(): string[] {
  return within(screen.getByRole("table", { name: "Liste des mandats" }))
    .getAllByRole("link", { name: /^M-/ })
    .map((link) => link.textContent);
}

describe("liste des mandats : recherche et filtres", () => {
  it("cherche dans l'adresse du bien", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandatsPage />);
    const search = await screen.findByRole("searchbox", { name: "Rechercher un mandat" });
    expect(search.getAttribute("placeholder")).toBe("Numéro, mandant, adresse du bien…");
    await user.type(search, "rue Vendôme");
    expect(numbers()).toEqual(["M-2025-0142"]);
    await user.clear(search);
    await user.type(search, "69130");
    expect(numbers()).toEqual(["M-2023-0071"]);
  });

  it("filtre par mandant", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandatsPage />);
    await screen.findByRole("table", { name: "Liste des mandats" });
    await pickOption(user, /^Mandant/, "Famille Bernard");
    expect(numbers()).toEqual(["M-2024-0058"]);
  });

  it("filtre par taux d'honoraires", async () => {
    const user = userEvent.setup();
    const data = createDemoData();
    const target = data.mandats.find((item) => item.id === "m-2025-0201");
    if (!target) throw new Error("Mandat de démonstration absent");
    target.feeBasisPoints = 800;
    renderPortefeuille(<MandatsPage />, createDemoSource(data));
    await screen.findByRole("table", { name: "Liste des mandats" });
    expect(numbers()).toHaveLength(6);
    await pickOption(user, /^Honoraires/, /^8\s%\sTTC/);
    expect(numbers()).toEqual(["M-2025-0201"]);
    await pickOption(user, /^Honoraires/, /^7\s%\sTTC/);
    expect(numbers()).toHaveLength(5);
  });

  it("filtre par ville du bien", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandatsPage />);
    await screen.findByRole("table", { name: "Liste des mandats" });
    await pickOption(user, /^Ville du bien/, "Écully");
    expect(numbers()).toEqual(["M-2023-0071"]);
  });

  it("propose les échéances à partir de l'année courante", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandatsPage />);
    await screen.findByRole("table", { name: "Liste des mandats" });
    await pickOption(user, /^Échéance/, "En 2028 ou après");
    expect(numbers()).toEqual(["M-2022-0019", "M-2025-0201"]);
  });
});

describe("fiche mandat : planche", () => {
  it("liste les biens avec leur adresse, sans encaissement ni état", async () => {
    renderPortefeuille(<MandatDetailPage id="m-2025-0142" />);
    const table = await screen.findByRole("table", { name: "Biens du mandat" });
    expect(within(table).getAllByRole("columnheader").map((header) => header.textContent)).toEqual(["Lot", "Adresse", "Locataire", "Loyer charges comprises"]);
    expect(within(table).getByText("14 rue de la République, 69002 Lyon")).toBeTruthy();
    expect(within(table).getByText("5 rue Vendôme, 69006 Lyon")).toBeTruthy();
  });

  it("nomme le reversement du mois en cours", async () => {
    renderPortefeuille(<MandatDetailPage id="m-2025-0142" />);
    expect(await screen.findByText("Reversement de novembre")).toBeTruthy();
    expect(screen.queryByText("Reversement du mois")).toBeNull();
  });
});
