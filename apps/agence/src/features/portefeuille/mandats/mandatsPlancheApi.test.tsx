import { screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactElement } from "react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation } from "../../../../test/navigation";
import { createApiPortefeuilleSource } from "../api/apiPortefeuille";
import { createApiMandatesSource } from "../api/mandatesSource";
import { ID, ORG, mandantRow, mandateDetail, mandateSummary, mockApi, orgPath, page, problem } from "../api/testing";
import type { MockRoute } from "../api/testing";
import { pickOption, renderPortefeuille } from "../testing";
import { MandatFormPage } from "./MandatFormPage";
import { MandatsPage } from "./MandatsPage";
import { MandatTerminationPage } from "./MandatTerminationPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

const NOW = new Date(2026, 10, 16, 10, 0, 0);
const mandatePath = (suffix = "") => orgPath(`/mandates/${ID.mandate}${suffix}`);

const formRoutes: Record<string, MockRoute> = {
  [`GET ${orgPath("/mandates/term-defaults")}`]: problem(404, "mandate_term_defaults_not_found", "Aucune condition par défaut."),
  [`GET ${orgPath("/parties")}`]: { body: page([{ id: ID.mandant, kind: "person", display_name: "Claire Vasseur", is_anonymized: false, archived_at: null }]) },
  [`GET ${orgPath("/units")}`]: { body: page([{ id: ID.unitA, reference: "A12", property: { id: ID.property, name: "Résidence du Port" }, archived_at: null }]) },
  [`GET ${orgPath("/catalog/vocabularies/mandate_type/terms")}`]: { body: { data: [{ id: ID.type, key: "gestion", labels: { fr: "Mandat de gestion" }, semantic_key: "management", archived: false }] } },
};

function renderApi(ui: ReactElement, routes: Record<string, MockRoute> = {}) {
  const api = mockApi({
    [`GET ${orgPath("/mandates")}`]: (call) => ({ body: page(call.search.get("archived") === "1" ? [] : [mandateSummary()]) }),
    [`GET ${orgPath("/mandates/mandants")}`]: { body: { data: [mandantRow()] } },
    [`GET ${mandatePath()}`]: { body: { data: mandateDetail() } },
    [`GET ${mandatePath("/end-request")}`]: { body: { data: null } },
    ...routes,
  });
  const mandates = createApiMandatesSource({ client: api.client, organizationId: ORG });
  const source = createApiPortefeuilleSource({ mandates, agencyName: "Agence Soleil", canWrite: true, now: () => NOW });
  return { ...api, ...renderPortefeuille(ui, source) };
}

beforeEach(() => {
  resetNavigation();
});

describe("nouveau mandat en mode api : planche", () => {
  it("reprend les libellés de la planche et le bouton Créer le mandat", async () => {
    renderApi(<MandatFormPage />, formRoutes);
    await screen.findByRole("heading", { level: 1, name: "Nouveau mandat" });

    expect(screen.getByRole("group", { name: "Mandant et biens" })).toBeTruthy();
    expect(screen.queryByRole("group", { name: "Mandant et lots" })).toBeNull();
    expect(screen.getByLabelText(/^Échéance/)).toBeTruthy();
    expect(screen.queryByLabelText(/Dernier jour du mandat/)).toBeNull();
    expect(screen.getByRole("button", { name: "Créer le mandat" })).toBeTruthy();
    expect(screen.queryByRole("button", { name: "Créer et activer le mandat" })).toBeNull();
  });

  it("montre la carte Contrôles sans inventer de vérification", async () => {
    renderApi(<MandatFormPage />, formRoutes);
    await screen.findByRole("heading", { level: 1, name: "Nouveau mandat" });

    const card = screen.getByRole("group", { name: "Contrôles" });
    expect(within(card).getByText(/Non disponible : la vérification du compte de reversement et de la garantie financière/)).toBeTruthy();
    expect(card.textContent).not.toContain("vérifié");
  });

  it("compte les champs obligatoires remplis et marque les sections", async () => {
    const user = userEvent.setup();
    renderApi(<MandatFormPage />, formRoutes);
    expect(await screen.findByText("5 champs obligatoires sur 9 remplis")).toBeTruthy();
    const nav = screen.getByRole("navigation", { name: "Aller à une section du formulaire" });
    expect(Array.from(nav.querySelectorAll("button")).map((button) => button.textContent)).toEqual([
      "1Mandant et biens",
      "2Honoraires et reversement",
      "3Durée",
      "4Mandat signé",
      "5Récapitulatif",
      "6Contrôles",
    ]);

    await pickOption(user, /Mandant/, /Claire Vasseur/);
    await pickOption(user, /Lot 1/, /A12/);
    await pickOption(user, /Base de calcul des honoraires/, /Loyer hors charges/);
    await user.type(screen.getByLabelText(/^Échéance/), "2029-11-30");

    expect(screen.getByText("9 champs obligatoires sur 9 remplis")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Mandant et biens, renseignée" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Honoraires et reversement, renseignée" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Durée, renseignée" })).toBeTruthy();
    expect(screen.queryByText(/Brouillon enregistré à/)).toBeNull();
  });
});

describe("fin de mandat en mode api : planche", () => {
  it("n'annonce pas de documents générés qui n'existent pas", async () => {
    renderApi(<MandatTerminationPage id={ID.mandate} />);
    const nav = await screen.findByRole("navigation", { name: "Aller à une section du formulaire" });

    expect(Array.from(nav.querySelectorAll("button")).map((button) => button.textContent)).toEqual(["1Fin du mandat", "2À faire avant la date d'effet", "3Conséquences"]);
    expect(screen.getByText("1 champ obligatoire sur 2 remplis")).toBeTruthy();
    expect(screen.queryByRole("group", { name: "Documents générés" })).toBeNull();
  });
});

describe("liste des mandats en mode api : planche", () => {
  it("propose les filtres Mandant et Honoraires mais pas de ville de bien inventée", async () => {
    renderApi(<MandatsPage />);
    await screen.findByRole("table", { name: "Liste des mandats" });

    expect(screen.getByRole("combobox", { name: /^Mandant/ })).toBeTruthy();
    expect(screen.getByRole("combobox", { name: /^Honoraires/ })).toBeTruthy();
    expect(screen.queryByRole("combobox", { name: /Ville du bien/ })).toBeNull();
    expect(screen.getByRole("searchbox", { name: "Rechercher un mandat" }).getAttribute("placeholder")).toBe("Numéro, mandant, adresse du bien…");
  });
});
