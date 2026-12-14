import { screen, waitFor, within } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation, router } from "../../../../test/navigation";
import { mandateListJson, mandateOverviewJson, renderConnected } from "../api/reportingTesting";
import { ID, ORG, mandateDetail, orgPath, page, problem, storedFileJson } from "../api/testing";
import type { MockRoute } from "../api/testing";
import { pickOption } from "../testing";
import { MandatDetailApiPage } from "./MandatDetailApiPage";
import { MandatFormPage } from "./MandatFormPage";
import { MandatTerminationApiPage } from "./MandatTerminationApiPage";
import { MandatsApiPage } from "./MandatsApiPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

const listPath = `/api/v1/org/${ORG}/reporting/mandates`;
const mandatePath = orgPath(`/mandates/${ID.mandate}`);
const previewPath = orgPath(`/reporting/mandates/${ID.mandate}/termination-preview`);

beforeEach(() => {
  resetNavigation();
});

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("liste connectée des mandats", () => {
  it("affiche les indicateurs, les onglets et les lignes de l'API", async () => {
    renderConnected(<MandatsApiPage />);
    const table = await screen.findByRole("table", { name: "Liste des mandats" });

    expect(screen.getByText("1 lot couvert")).toBeTruthy();
    expect(screen.getByRole("tab", { name: /Demandes de fin de mandat/ })).toBeTruthy();
    expect(screen.getByRole("tab", { name: /Archivés/ })).toBeTruthy();
    expect(screen.queryByRole("tab", { name: /Brouillons/ })).toBeNull();
    expect(within(table).getByRole("link", { name: /M-2026-0001/ })).toBeTruthy();
  });

  it("demande à l'API les mandats terminés", async () => {
    const { user, callsTo } = renderConnected(<MandatsApiPage />, { [`GET ${listPath}`]: (call) => ({ body: mandateListJson(call.search.get("view") === "ended" ? { data: [] } : {}) }) });
    await screen.findByRole("table", { name: "Liste des mandats" });

    await user.click(screen.getByRole("tab", { name: /Terminés/ }));

    await waitFor(() => { expect(callsTo("GET", listPath).some((call) => call.search.get("view") === "ended")).toBe(true); });
    await waitFor(() => { expect(screen.queryByRole("table", { name: "Liste des mandats" })).toBeNull(); });
  });
});

describe("fiche connectée d'un mandat", () => {
  it("montre les conditions, les biens loués et l'historique daté", async () => {
    renderConnected(<MandatDetailApiPage id={ID.mandate} />);
    await screen.findByRole("heading", { level: 1, name: /Mandat M-2026-0001/ });

    expect(screen.getByText("Galian")).toBeTruthy();
    expect(screen.getByRole("table", { name: "Biens loués du mandat" })).toBeTruthy();
    expect(screen.getByText("Mandat signé")).toBeTruthy();
    expect(screen.getByRole("tab", { name: /Historique/ }).textContent).toContain("2");
  });

  it("n'affiche pas de garantie financière quand l'agence n'en a pas déclaré", async () => {
    const overview = mandateOverviewJson({ agency: { legal_name: null, guarantee_provider: null, professional_card_number: null } });
    renderConnected(<MandatDetailApiPage id={ID.mandate} />, { [`GET ${orgPath(`/reporting/mandates/${ID.mandate}`)}`]: { body: overview } });
    await screen.findByRole("heading", { level: 1, name: /Mandat M-2026-0001/ });

    expect(screen.queryByText("Garantie financière")).toBeNull();
  });
});

describe("fin de mandat connectée", () => {
  async function fill(user: ReturnType<typeof renderConnected>["user"]) {
    await screen.findByRole("heading", { level: 1, name: "Mettre fin au mandat M-2026-0001" });
    await pickOption(user, /Motif/, /Commun accord|accord/i);
    await user.type(screen.getByLabelText(/^Date d'effet/), "2027-03-31");
  }

  it("annonce les conséquences puis n'écrit qu'après confirmation", async () => {
    const { user, callsTo } = renderConnected(<MandatTerminationApiPage id={ID.mandate} />, {
      [`POST ${mandatePath}/terminate`]: { body: { data: mandateDetail() } },
    });
    await fill(user);
    expect(await screen.findByText("Un impayé et un reversement sont en cours")).toBeTruthy();
    await waitFor(() => { expect(callsTo("GET", previewPath).some((call) => call.search.get("effective_on") === "2027-03-31")).toBe(true); });

    await user.click(screen.getByRole("button", { name: "Mettre fin au mandat" }));
    const dialog = await screen.findByRole("dialog");
    expect(callsTo("POST", `${mandatePath}/terminate`)).toHaveLength(0);

    await user.click(within(dialog).getByRole("button", { name: "Confirmer la fin du mandat" }));
    await waitFor(() => { expect(callsTo("POST", `${mandatePath}/terminate`)).toHaveLength(1); });
    await waitFor(() => { expect(router.push).toHaveBeenCalled(); });
  });

  it("refuse une date qui ne respecte pas le préavis", async () => {
    const { user, callsTo } = renderConnected(<MandatTerminationApiPage id={ID.mandate} />);
    await screen.findByRole("heading", { level: 1, name: "Mettre fin au mandat M-2026-0001" });
    await user.type(screen.getByLabelText(/^Date d'effet/), "2026-12-01");

    await user.click(screen.getByRole("button", { name: "Mettre fin au mandat" }));

    expect(screen.queryByRole("dialog")).toBeNull();
    expect(callsTo("POST", `${mandatePath}/terminate`)).toHaveLength(0);
  });

  it("dit que les conséquences ne sont pas vérifiées quand la lecture échoue", async () => {
    renderConnected(<MandatTerminationApiPage id={ID.mandate} />, { [`GET ${previewPath}`]: problem(409, "mandate_not_running", "Ce mandat n'est pas en cours.") });

    expect(await screen.findByText("Conséquences non vérifiées")).toBeTruthy();
    expect(screen.getAllByText("Non vérifiable").length).toBeGreaterThan(0);
  });

  it("est refusée à un comptable", async () => {
    renderConnected(<MandatTerminationApiPage id={ID.mandate} />, {}, "accountant");

    await screen.findByRole("link", { name: "Retour au mandat" });
    expect(screen.queryByRole("button", { name: "Mettre fin au mandat" })).toBeNull();
  });
});

describe("nouveau mandat connecté avec mandat signé", () => {
  const formRoutes: Record<string, MockRoute> = {
    [`GET ${orgPath("/mandates/term-defaults")}`]: problem(404, "mandate_term_defaults_not_found", "Aucune condition par défaut."),
    [`GET ${orgPath("/parties")}`]: { body: page([{ id: ID.mandant, kind: "person", display_name: "Claire Vasseur", is_anonymized: false, archived_at: null }]) },
    [`GET ${orgPath("/units")}`]: { body: page([{ id: ID.unitA, reference: "A12", property: { id: ID.property, name: "Résidence du Port" }, archived_at: null }]) },
    [`GET ${orgPath("/catalog/vocabularies/mandate_type/terms")}`]: { body: { data: [{ id: ID.type, key: "gestion", labels: { fr: "Mandat de gestion" }, semantic_key: "management", archived: false }] } },
    [`POST ${orgPath("/mandates")}`]: { status: 201, body: { data: mandateDetail({ status: "draft", lock_version: 1 }) } },
    [`GET ${mandatePath}`]: { body: { data: mandateDetail({ status: "draft", lock_version: 1 }) } },
    [`POST ${mandatePath}/activate`]: { body: { data: mandateDetail() } },
  };

  async function submit(user: ReturnType<typeof renderConnected>["user"], container: HTMLElement) {
    await screen.findByRole("heading", { level: 1, name: "Nouveau mandat" });
    await pickOption(user, /Mandant/, /Claire Vasseur/);
    await pickOption(user, /Lot 1/, /A12/);
    await pickOption(user, /Base de calcul des honoraires/, /Loyer hors charges/);
    await user.type(screen.getByLabelText(/^Échéance/), "2029-11-30");
    await user.type(screen.getByLabelText("Date de signature"), "2026-11-10");
    const input = container.querySelector<HTMLInputElement>('input[type="file"]');
    if (!input) throw new Error("Champ de fichier absent");
    await user.upload(input, new File(["%PDF-1.4"], "mandat.pdf", { type: "application/pdf" }));
    await user.click(screen.getByRole("button", { name: "Créer le mandat" }));
  }

  it("dépose le PDF puis active le mandat avec ce fichier", async () => {
    const { user, container, callsTo } = renderConnected(<MandatFormPage />, { ...formRoutes, [`POST ${orgPath("/documents/files")}`]: { status: 201, body: { data: storedFileJson() } } });

    await submit(user, container);

    await waitFor(() => { expect(callsTo("POST", `${mandatePath}/activate`)).toHaveLength(1); });
    expect(callsTo("POST", `${mandatePath}/activate`)[0]?.body).toEqual({ lock_version: 1, signed_on: "2026-11-10", signed_file_id: ID.storedFile });
    expect(callsTo("POST", orgPath("/documents/files"))[0]?.form?.get("subject_id")).toBe(ID.mandate);
    await waitFor(() => { expect(router.push).toHaveBeenCalledWith(`/mandats/${ID.mandate}`); });
  });

  it("garde le brouillon et le dit quand le dépôt échoue", async () => {
    const { user, container, callsTo } = renderConnected(<MandatFormPage />, { ...formRoutes, [`POST ${orgPath("/documents/files")}`]: problem(422, "validation_failed", "Fichier refusé.") });

    await submit(user, container);

    expect(await screen.findByText("Brouillon enregistré, activation impossible")).toBeTruthy();
    expect(callsTo("POST", `${mandatePath}/activate`)).toHaveLength(0);
  });
});
