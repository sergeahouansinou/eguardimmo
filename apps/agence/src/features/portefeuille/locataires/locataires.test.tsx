import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { expectNoA11yViolations } from "../../../../test/axe";
import { resetNavigation } from "../../../../test/navigation";
import { createDemoSource, parsePortefeuille } from "../source";
import { createDemoData } from "../demo";
import { failingSource, renderPortefeuille } from "../testing";
import { LocataireDetailPage } from "./LocataireDetailPage";
import { LocatairesPage } from "./LocatairesPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

const norm = (text: string | null): string => (text ?? "").replace(/[\u00a0\u202f]/g, " ");

beforeEach(() => {
  resetNavigation();
});

describe("liste des locataires", () => {
  it("affiche les locataires en cours et alerte sur les retards", async () => {
    const { container } = renderPortefeuille(<LocatairesPage />);
    expect(await screen.findByRole("heading", { level: 1, name: "Locataires" })).toBeTruthy();
    const table = screen.getByRole("table", { name: "Liste des locataires" });
    expect(within(table).getByText("Anaïs Roux")).toBeTruthy();
    expect(within(table).queryByText("Pauline Lefort")).toBeNull();
    expect(screen.getByText(/3 locataires en retard de paiement, 1 260 € au total/)).toBeTruthy();
    await expectNoA11yViolations(container);
  });

  it("filtre les impayés d'après l'adresse (?situation=impaye)", async () => {
    resetNavigation("situation=impaye");
    renderPortefeuille(<LocatairesPage />);
    const table = await screen.findByRole("table", { name: "Liste des locataires" });
    expect(within(table).getByText("Anaïs Roux")).toBeTruthy();
    expect(within(table).queryByText("Thomas Girard")).toBeNull();
  });

  it("liste les locataires archivés dans leur onglet", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<LocatairesPage />);
    await user.click(await screen.findByRole("tab", { name: /Anciens locataires/ }));
    const table = screen.getByRole("table", { name: "Liste des locataires" });
    expect(within(table).getByText("Pauline Lefort")).toBeTruthy();
    expect(within(table).queryByText("Anaïs Roux")).toBeNull();
  });

  it("exporte les colonnes choisies pour la vue actuelle", async () => {
    const user = userEvent.setup();
    const createObjectURL = vi.fn<(blob: Blob) => string>(() => "blob:csv");
    Object.assign(URL, { createObjectURL, revokeObjectURL: vi.fn() });
    resetNavigation("situation=impaye");
    renderPortefeuille(<LocatairesPage />);
    await user.click(await screen.findByRole("button", { name: "Exporter" }));
    const dialog = await screen.findByRole("dialog", { name: "Exporter les locataires" });
    expect(within(dialog).getByRole("radio", { name: "Excel" })).toHaveProperty("disabled", true);
    await user.click(within(dialog).getByRole("checkbox", { name: "Mandant" }));
    await user.click(within(dialog).getByRole("button", { name: /^Exporter 3 lignes$/ }));
    const blob = createObjectURL.mock.calls[0]?.[0];
    if (!blob) throw new Error("Aucun fichier exporté");
    const lines = (await blob.text()).split(/\r?\n/).filter(Boolean);
    expect(lines[0]).not.toContain("Mandant");
    expect(lines[0]).toContain("Locataire");
    expect(lines).toHaveLength(4);
    expect(lines.some((line) => line.includes("Thomas Girard"))).toBe(false);
    expect(screen.queryByRole("dialog", { name: "Exporter les locataires" })).toBeNull();
  });

  it("affiche les actions, les dettes en cours et les onglets de la planche", async () => {
    renderPortefeuille(<LocatairesPage />);
    await screen.findByRole("heading", { level: 1, name: "Locataires" });
    expect(screen.getByRole("link", { name: "Ajouter un locataire" }).getAttribute("href")).toBe("/locataires/invitation");
    expect(screen.getByRole("link", { name: "Relancer les débiteurs" }).getAttribute("href")).toBe("/finances/impayes");
    const kpi = screen.getByRole("region", { name: "Dettes en cours" });
    expect(norm(kpi.textContent)).toContain("1 260 €");
    expect(norm(kpi.textContent)).toContain("3 locataires, la plus ancienne : 25 jours");
    expect(within(kpi).getByRole("link", { name: "Localiser les dettes" }).getAttribute("href")).toBe("/finances/impayes/balance-agee");
    expect(screen.getByRole("tab", { name: /En dette/ }).textContent).toContain("3");
    expect(screen.queryByRole("tab", { name: /Impayés/ })).toBeNull();
    expect(screen.queryByRole("tab", { name: /Archivés/ })).toBeNull();
  });

  it("filtre par type de location, ancienneté et montant dû", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<LocatairesPage />);
    const table = async () => within(await screen.findByRole("table", { name: "Liste des locataires" }));
    await user.click(await screen.findByRole("combobox", { name: /Type de location/ }));
    await user.click(await screen.findByRole("option", { name: "Meublé" }));
    expect((await table()).getByText("Anaïs Roux")).toBeTruthy();
    expect((await table()).queryByText("Thomas Girard")).toBeNull();

    await user.click(screen.getByRole("combobox", { name: /Type de location/ }));
    await user.click(await screen.findByRole("option", { name: "Tous" }));
    await user.click(screen.getByRole("combobox", { name: /Ancienneté de la dette/ }));
    await user.click(await screen.findByRole("option", { name: "0 à 30 jours" }));
    expect((await table()).getByText("Louis Petit")).toBeTruthy();
    expect((await table()).queryByText("Thomas Girard")).toBeNull();

    await user.click(screen.getByRole("combobox", { name: /Ancienneté de la dette/ }));
    await user.click(await screen.findByRole("option", { name: /Ancienneté : toutes/ }));
    await user.type(screen.getByRole("textbox", { name: "Dette d’au moins" }), "500");
    expect((await table()).getByText("Louis Petit")).toBeTruthy();
    expect((await table()).queryByText("Anaïs Roux")).toBeNull();
  });

  it("filtre par entrée dans les lieux", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<LocatairesPage />);
    await user.click(await screen.findByRole("combobox", { name: /Entrée dans les lieux/ }));
    await user.click(await screen.findByRole("option", { name: "Depuis plus de 3 ans" }));
    const table = within(screen.getByRole("table", { name: "Liste des locataires" }));
    expect(table.getByText("Olivier Blanc")).toBeTruthy();
    expect(table.queryByText("Anaïs Roux")).toBeNull();
  });

  it("signale l'absence de résultat", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<LocatairesPage />);
    await user.type(await screen.findByRole("searchbox", { name: "Rechercher un locataire" }), "zzzz");
    expect(screen.getByText(/Aucun locataire/)).toBeTruthy();
  });

  it("signale l'erreur de chargement", async () => {
    renderPortefeuille(<LocatairesPage />, failingSource());
    expect(await screen.findByText(/n'a pas pu être chargé/)).toBeTruthy();
  });
});

describe("fiche locataire", () => {
  it("présente le solde, le loyer et la ponctualité", async () => {
    const { container } = renderPortefeuille(<LocataireDetailPage id="anais-roux" />);
    expect(await screen.findByRole("heading", { level: 1, name: /Anaïs Roux/ })).toBeTruthy();
    expect(screen.getByText("−450,00 €")).toBeTruthy();
    expect(screen.getByText("450 € par mois")).toBeTruthy();
    expect(screen.getByText("88 %")).toBeTruthy();
    expect(screen.getByRole("link", { name: "Enregistrer un paiement" })).toBeTruthy();
    await expectNoA11yViolations(container);
  });

  it("affiche le bandeau de dette sous l'en-tête d'un locataire en retard et aucun pour un locataire à jour", async () => {
    const { unmount } = renderPortefeuille(<LocataireDetailPage id="anais-roux" />);
    const banner = await screen.findByRole("alert");
    expect(norm(banner.textContent)).toContain("Dette de 450,00 € depuis 12 jours");
    expect(banner.textContent).toContain("Échéance du 01/11/2026 impayée");
    unmount();
    renderPortefeuille(<LocataireDetailPage id="thomas-girard" />);
    await screen.findByRole("heading", { level: 1, name: /Thomas Girard/ });
    expect(screen.queryByRole("alert")).toBeNull();
  });

  it("déplie toutes les dernières activités avec Tout voir", async () => {
    const user = userEvent.setup();
    const data = createDemoData();
    data.events.push(
      { id: "e9a", kind: "locataire", subjectId: "anais-roux", dateIso: "2026-10-12", title: "Relance, loyer d'octobre", detail: "E-mail · Sophie Delmas", tone: "neutral" },
      { id: "e9b", kind: "locataire", subjectId: "anais-roux", dateIso: "2026-10-02", title: "Échéance d'octobre réglée", detail: "450 € encaissés", tone: "success", badge: "Payé" },
    );
    renderPortefeuille(<LocataireDetailPage id="anais-roux" />, createDemoSource(data));
    const section = within(await screen.findByRole("region", { name: "Dernières activités" }));
    const titles = () => screen.getByRole("region", { name: "Dernières activités" }).querySelectorAll(".text-body-strong").length;
    const button = section.getByRole("button", { name: /^Tout voir, \d+$/ });
    const total = Number(/\d+$/.exec(button.textContent)?.[0]);
    expect(total).toBeGreaterThan(3);
    expect(titles()).toBe(3);
    await user.click(button);
    expect(titles()).toBe(total);
    await user.click(section.getByRole("button", { name: "Réduire" }));
    expect(titles()).toBe(3);
  });

  it("n'offre pas de relance à un locataire à jour", async () => {
    renderPortefeuille(<LocataireDetailPage id="thomas-girard" />);
    await screen.findByRole("heading", { level: 1, name: /Thomas Girard/ });
    expect(screen.queryByRole("link", { name: "Relancer" })).toBeNull();
  });

  it("affiche les onglets Paiements et Messages", async () => {
    const user = userEvent.setup();
    renderPortefeuille(<LocataireDetailPage id="anais-roux" />);
    await user.click(await screen.findByRole("tab", { name: /Paiements/ }));
    expect(within(screen.getByRole("tabpanel")).getByRole("table", { name: "Paiements du locataire" })).toBeTruthy();
    await user.click(screen.getByRole("tab", { name: /Messages/ }));
    expect(within(screen.getByRole("tabpanel")).getByText("Je règle le 15/11")).toBeTruthy();
  });

  it("signale un locataire introuvable", async () => {
    renderPortefeuille(<LocataireDetailPage id="inconnu" />);
    expect(await screen.findByRole("heading", { level: 1, name: "Locataire introuvable" })).toBeTruthy();
  });

  it("modifie l'e-mail et refuse une saisie invalide", async () => {
    const user = userEvent.setup();
    const { source } = renderPortefeuille(<LocataireDetailPage id="anais-roux" />);
    await user.click(await screen.findByRole("button", { name: "Modifier" }));
    const dialog = await screen.findByRole("dialog");
    const email = within(dialog).getByRole("textbox", { name: "E-mail" });
    await user.clear(email);
    await user.type(email, "pas-un-email");
    await user.click(within(dialog).getByRole("button", { name: "Enregistrer" }));
    expect(await within(dialog).findByText(/adresse e-mail valide/)).toBeTruthy();
    await user.clear(email);
    await user.type(email, "anais.nouvelle@example.com");
    await user.click(within(dialog).getByRole("button", { name: "Enregistrer" }));
    await waitFor(async () => {
      expect(parsePortefeuille(await source.load()).locataires.find((item) => item.id === "anais-roux")?.email).toBe("anais.nouvelle@example.com");
    });
    expect(await screen.findByText("anais.nouvelle@example.com")).toBeTruthy();
  });
});
