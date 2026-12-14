import { screen, waitFor } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { resetNavigation, router } from "../../../../test/navigation";
import { renderConnected } from "../api/reportingTesting";
import { ID, orgPath, problem, storedFileJson } from "../api/testing";
import type { MockRoute } from "../api/testing";
import { MandantFormApiPage } from "./MandantFormApiPage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

const partiesPath = orgPath("/parties");
const bankPath = orgPath(`/parties/${ID.mandant}/bank-accounts`);
const filesPath = orgPath("/documents/files");
const IBAN = "FR76 3000 6000 0112 3456 7890 189";

const created: MockRoute = { status: 201, body: { data: { id: ID.mandant, kind: "person", display_name: "Claire Vasseur" } } };
const saved: Record<string, MockRoute> = {
  [`POST ${partiesPath}`]: created,
  [`POST ${bankPath}`]: { status: 201, body: { data: {} } },
  [`POST ${filesPath}`]: { status: 201, body: { data: storedFileJson() } },
};

beforeEach(() => {
  resetNavigation();
});

afterEach(() => {
  vi.unstubAllGlobals();
});

async function fill(user: ReturnType<typeof renderConnected>["user"]) {
  await screen.findByRole("heading", { level: 1, name: "Nouveau mandant" });
  await user.type(screen.getByLabelText("Prénom *"), "Claire");
  await user.type(screen.getByLabelText("Nom *"), "Vasseur");
  await user.type(screen.getByLabelText("E-mail *"), "claire.vasseur@example.com");
  await user.type(screen.getByLabelText("Titulaire du compte *"), "Claire Vasseur");
  await user.type(screen.getByLabelText("IBAN *"), IBAN);
  await user.click(screen.getByRole("switch", { name: "Inviter le mandant par e-mail" }));
}

describe("nouveau mandant connecté", () => {
  it("crée la partie puis le compte de reversement, et ouvre le formulaire de mandat", async () => {
    const { user, callsTo } = renderConnected(<MandantFormApiPage />, saved);
    await fill(user);
    expect(screen.getByText("5 champs obligatoires sur 5 remplis")).toBeTruthy();

    await user.click(screen.getByRole("button", { name: "Enregistrer et créer le mandat" }));

    await waitFor(() => { expect(router.push).toHaveBeenCalledWith(expect.stringContaining(`?mandant=${ID.mandant}`)); });
    expect(callsTo("POST", partiesPath)[0]?.body).toEqual({
      kind: "person",
      first_name: "Claire",
      last_name: "Vasseur",
      contact_points: [{ type: "email", value: "claire.vasseur@example.com", primary: true }],
    });
    expect(callsTo("POST", bankPath)[0]?.body).toEqual({ iban: "FR7630006000011234567890189", holder_name: "Claire Vasseur" });
  });

  it("n'envoie rien tant que l'IBAN est faux", async () => {
    const { user, callsTo } = renderConnected(<MandantFormApiPage />, saved);
    await fill(user);
    await user.clear(screen.getByLabelText("IBAN *"));
    await user.type(screen.getByLabelText("IBAN *"), "FR00 1234");

    await user.click(screen.getByRole("button", { name: "Enregistrer le mandant" }));

    expect(await screen.findByText(/Cet IBAN n'est pas valide/)).toBeTruthy();
    expect(callsTo("POST", partiesPath)).toHaveLength(0);
  });

  it("garde la fiche créée et le dit quand l'IBAN exige la double authentification", async () => {
    const { user } = renderConnected(<MandantFormApiPage />, { ...saved, [`POST ${bankPath}`]: problem(403, "two_factor_required", "Double authentification requise.") });
    await fill(user);

    await user.click(screen.getByRole("button", { name: "Enregistrer le mandant" }));

    expect(await screen.findByText("La fiche de Claire Vasseur est créée, mais tout n'a pas été enregistré")).toBeTruthy();
    expect(screen.getByRole("link", { name: "Ouvrir Connexion et sécurité" })).toBeTruthy();
    expect(router.push).not.toHaveBeenCalled();
  });

  it("renvoie seulement l'IBAN au nouvel essai, sans recréer la fiche", async () => {
    let attempts = 0;
    const bank: MockRoute = () => {
      attempts += 1;
      return attempts === 1 ? problem(403, "reauthentication_required", "Confirmation requise.") : { status: 201, body: { data: {} } };
    };
    const { user, callsTo } = renderConnected(<MandantFormApiPage />, { ...saved, [`POST ${bankPath}`]: bank });
    await fill(user);
    await user.click(screen.getByRole("button", { name: "Enregistrer le mandant" }));

    await user.click(await screen.findByRole("button", { name: "Réessayer" }));

    await waitFor(() => { expect(router.push).toHaveBeenCalled(); });
    expect(callsTo("POST", bankPath)).toHaveLength(2);
    expect(callsTo("POST", partiesPath)).toHaveLength(1);
  });

  it("propose de créer quand même en cas de doublon", async () => {
    const reply: MockRoute = (call) => ((call.body as { allow_duplicate?: boolean }).allow_duplicate ? created : problem(409, "party_possible_duplicate", "Doublon possible."));
    const { user, callsTo } = renderConnected(<MandantFormApiPage />, { ...saved, [`POST ${partiesPath}`]: reply });
    await fill(user);
    await user.click(screen.getByRole("button", { name: "Enregistrer le mandant" }));

    await user.click(await screen.findByRole("button", { name: "Créer quand même" }));

    await waitFor(() => { expect(router.push).toHaveBeenCalled(); });
    expect(callsTo("POST", partiesPath)).toHaveLength(2);
  });

  it("est refusé à un comptable", async () => {
    renderConnected(<MandantFormApiPage />, {}, "accountant");

    await screen.findByRole("link", { name: "Retour aux mandants" });
    expect(screen.queryByRole("button", { name: "Enregistrer le mandant" })).toBeNull();
  });
});
