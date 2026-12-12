import { screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation } from "../../../../test/navigation";
import { agenceRoutes } from "@/espace/routes";
import { createDemoData } from "../demo";
import { createDemoSource } from "../source";
import { pickOption, renderPortefeuille } from "../testing";
import { MandantsPage } from "./MandantsPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

beforeEach(() => {
  resetNavigation();
});

function tableOf() {
  return screen.getByRole("table", { name: "Liste des mandants" });
}

function names(): string[] {
  return within(tableOf())
    .getAllByRole("link", { name: /^(?!Ouvrir)/ })
    .map((link) => link.textContent);
}

describe("liste des mandants : onglets", () => {
  it("compte les mandants par onglet", async () => {
    renderPortefeuille(<MandantsPage />);
    await screen.findByRole("table", { name: "Liste des mandants" });
    const tabs = screen.getByRole("tablist", { name: "Segments de mandants" });
    expect(within(tabs).getAllByRole("tab").map((tab) => tab.textContent)).toEqual(["Tous6", "Actifs4", "À renouveler2", "Sans IBAN0", "Archivés0"]);
  });

  it("limite la liste aux mandats actifs", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandantsPage />);
    await user.click(await screen.findByRole("tab", { name: /Actifs/ }));
    expect(names()).toEqual(["Marc Chevalier", "Famille Bernard", "SCI Les Acacias", "Nadia Benali"]);
  });

  it("isole les mandants sans IBAN", async () => {
    const user = userEvent.setup();
    const data = createDemoData();
    const target = data.mandants.find((item) => item.id === "paul-lemoine");
    if (!target) throw new Error("Mandant de démonstration absent");
    delete target.ibanLast4;
    renderPortefeuille(<MandantsPage />, createDemoSource(data));
    await user.click(await screen.findByRole("tab", { name: /Sans IBAN/ }));
    expect(names()).toEqual(["Paul Lemoine"]);
  });

  it("range les mandants dont tous les mandats sont terminés dans Archivés", async () => {
    const user = userEvent.setup();
    const data = createDemoData();
    for (const mandat of data.mandats) if (mandat.mandantId === "nadia-benali") mandat.status = "termine";
    renderPortefeuille(<MandantsPage />, createDemoSource(data));
    await screen.findByRole("table", { name: "Liste des mandants" });
    expect(names()).not.toContain("Nadia Benali");
    await user.click(screen.getByRole("tab", { name: /Archivés/ }));
    expect(names()).toEqual(["Nadia Benali"]);
  });
});

describe("liste des mandants : tableau et recherche", () => {
  it("affiche l'avatar d'initiales et la colonne Biens avec le nombre de lots", async () => {
    renderPortefeuille(<MandantsPage />);
    await screen.findByRole("table", { name: "Liste des mandants" });
    expect(within(tableOf()).getByRole("columnheader", { name: "Biens" })).toBeTruthy();
    expect(within(tableOf()).queryByRole("columnheader", { name: "Lots" })).toBeNull();
    const row = within(tableOf()).getByRole("link", { name: "Marc Chevalier" }).closest("tr");
    if (!row) throw new Error("Ligne absente");
    expect(within(row).getByText("MC")).toBeTruthy();
    expect(within(row).getByText("2 lots")).toBeTruthy();
  });

  it("cherche dans le nom, la société, l'e-mail et la fin de l'IBAN", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandantsPage />);
    const search = await screen.findByRole("searchbox", { name: "Rechercher un mandant" });
    expect(search.getAttribute("placeholder")).toBe("Nom, société, e-mail, IBAN…");
    await user.type(search, "famille.bernard@example.com");
    expect(names()).toEqual(["Famille Bernard"]);
    await user.clear(search);
    await user.type(search, "2031");
    expect(names()).toEqual(["Marc Chevalier"]);
    await user.clear(search);
    await user.type(search, "indivision");
    expect(names()).toEqual(["Famille Bernard"]);
  });
});

describe("liste des mandants : filtres", () => {
  it("filtre par fin du mandat", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandantsPage />);
    await screen.findByRole("table", { name: "Liste des mandants" });
    await pickOption(user, /^Fin du mandat/, "En 2027");
    expect(names()).toEqual(["Marc Chevalier", "Famille Bernard", "Paul Lemoine"]);
    await pickOption(user, /^Fin du mandat/, "En 2028 ou après");
    expect(names()).toEqual(["SCI Les Acacias", "Nadia Benali"]);
  });

  it("filtre par ville des biens", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandantsPage />);
    await screen.findByRole("table", { name: "Liste des mandants" });
    await pickOption(user, /^Ville des biens/, "Écully");
    expect(names()).toEqual(["Hélène Roussel"]);
  });

  it("garde les mandants qui ont une dette locataire", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<MandantsPage />);
    await screen.findByRole("table", { name: "Liste des mandants" });
    const chip = screen.getByRole("button", { name: "Avec dette locataire" });
    expect(chip.getAttribute("aria-pressed")).toBe("false");
    await user.click(chip);
    expect(chip.getAttribute("aria-pressed")).toBe("true");
    expect(names()).toContain("Marc Chevalier");
    expect(names()).toContain("Famille Bernard");
    expect(names()).not.toContain("Hélène Roussel");
  });
});

describe("liste des mandants : cartes", () => {
  it("annonce le total à reverser, la date des virements et le lien pour les préparer", async () => {
    renderPortefeuille(<MandantsPage />);
    await screen.findByRole("table", { name: "Liste des mandants" });
    const card = screen.getByRole("region", { name: "À reverser" });
    expect(card.textContent.replace(/\s/g, " ")).toContain("11 104,20 €");
    expect(card.textContent).toContain("virements prévus le 05/12/2026");
    expect(within(card).getByRole("link", { name: "Préparer les virements" }).getAttribute("href")).toBe(agenceRoutes.reversementLot);
  });

  it("renvoie vers les mandats à renouveler", async () => {
    renderPortefeuille(<MandantsPage />);
    await screen.findByRole("table", { name: "Liste des mandants" });
    const card = screen.getByRole("region", { name: "Mandats à renouveler" });
    expect(within(card).getByText("2")).toBeTruthy();
    const link = within(card).getByRole("link", { name: "Voir les mandats à renouveler" });
    expect(link.textContent).toBe("Voir");
    expect(link.getAttribute("href")).toBe(`${agenceRoutes.mandats}?etat=a_renouveler`);
  });

  it("n'affiche ni lien ni montant quand aucun reversement n'est à préparer", async () => {
    const data = createDemoData();
    for (const bail of data.baux) bail.overdueSinceIso = bail.startIso;
    renderPortefeuille(<MandantsPage />, createDemoSource(data));
    await screen.findByRole("table", { name: "Liste des mandants" });
    const card = screen.getByRole("region", { name: "À reverser" });
    expect(card.textContent).toContain("aucun virement à préparer");
    expect(within(card).queryByRole("link", { name: "Préparer les virements" })).toBeNull();
  });
});
