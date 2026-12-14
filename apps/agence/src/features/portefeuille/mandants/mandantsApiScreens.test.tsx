import { screen, waitFor, within } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation } from "../../../../test/navigation";
import { mandantListJson, mandantOverviewJson, renderConnected } from "../api/reportingTesting";
import { ID, ORG, orgPath, problem } from "../api/testing";
import { MandantDetailApiPage } from "./MandantDetailApiPage";
import { MandantsApiPage } from "./MandantsApiPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

const listPath = `/api/v1/org/${ORG}/reporting/mandants`;

beforeEach(() => {
  resetNavigation();
});

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("liste connectée des mandants", () => {
  it("affiche les indicateurs, les onglets comptés et les lignes de l'API", async () => {
    renderConnected(<MandantsApiPage />);
    const table = await screen.findByRole("table", { name: "Liste des mandants" });

    expect(screen.getByText("Les propriétaires qui vous confient leurs biens, avec leurs lots et ce qui leur revient.")).toBeTruthy();
    expect(screen.getByRole("tab", { name: /Sans IBAN/ }).textContent).toContain("0");
    expect(screen.getByText("virements prévus le 05/12")).toBeTruthy();
    expect(within(table).getByRole("link", { name: "Claire Vasseur" })).toBeTruthy();
    expect(within(table).getByRole("link", { name: /M-2026-0001/ })).toBeTruthy();
    expect(screen.getByText("Affichage de 1 à 1 sur 1")).toBeTruthy();
  });

  it("transmet la recherche et l'onglet à l'API", async () => {
    const { user, callsTo } = renderConnected(<MandantsApiPage />);
    await screen.findByRole("table", { name: "Liste des mandants" });

    await user.click(screen.getByRole("tab", { name: /Archivés/ }));
    await waitFor(() => { expect(callsTo("GET", listPath).some((call) => call.search.get("view") === "archived")).toBe(true); });
    await user.type(screen.getByRole("searchbox", { name: "Rechercher un mandant" }), "Vasseur");
    await waitFor(() => { expect(callsTo("GET", listPath).some((call) => call.search.get("q") === "Vasseur")).toBe(true); });
  });

  it("annonce l'absence de résultat sans inventer de ligne", async () => {
    renderConnected(<MandantsApiPage />, { [`GET ${listPath}`]: { body: mandantListJson({ data: [] }) } });

    expect(await screen.findByText("Aucun mandant ne correspond")).toBeTruthy();
    expect(screen.queryByRole("table", { name: "Liste des mandants" })).toBeNull();
  });

  it("n'offre pas la création à un comptable", async () => {
    renderConnected(<MandantsApiPage />, {}, "accountant");
    await screen.findByRole("table", { name: "Liste des mandants" });

    expect(screen.queryByRole("link", { name: "Nouveau mandant" })).toBeNull();
    expect(screen.queryByRole("button", { name: "Préparer les virements" })).toBeNull();
  });
});

describe("fiche connectée d'un mandant", () => {
  const overviewPath = orgPath(`/reporting/mandants/${ID.mandant}`);

  it("reprend les indicateurs, les biens, les coordonnées masquées et l'impayé", async () => {
    renderConnected(<MandantDetailApiPage id={ID.mandant} />);
    await screen.findByRole("heading", { level: 1, name: /Claire Vasseur/ });

    expect(screen.getByRole("table", { name: "Biens sous mandat du mandant" })).toBeTruthy();
    expect(screen.getByText("IBAN •••• 0189")).toBeTruthy();
    expect(screen.queryByText("+33612345678")).toBeNull();
    expect(screen.getByRole("link", { name: "Préparer le reversement" })).toBeTruthy();
    expect(screen.getByText("Impayé en cours")).toBeTruthy();
  });

  it("dit que les fonds ne sont pas activés au lieu d'afficher zéro", async () => {
    renderConnected(<MandantDetailApiPage id={ID.mandant} />, { [`GET ${overviewPath}`]: { body: mandantOverviewJson({ payable: null }) } });
    await screen.findByRole("heading", { level: 1, name: /Claire Vasseur/ });

    expect(screen.getByText("les fonds des mandants ne sont pas activés")).toBeTruthy();
    expect(screen.queryByRole("link", { name: "Préparer le reversement" })).toBeNull();
  });

  it("signale un mandant introuvable", async () => {
    renderConnected(<MandantDetailApiPage id={ID.mandant} />, { [`GET ${overviewPath}`]: problem(404, "report_mandant_not_found", "Mandant introuvable.") });

    expect(await screen.findByText("Mandant introuvable")).toBeTruthy();
  });
});
