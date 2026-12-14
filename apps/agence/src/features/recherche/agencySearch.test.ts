import { describe, expect, it } from "vitest";
import { ORG, mockApi, orgPath } from "../portefeuille/api/testing";
import type { MockRoute } from "../portefeuille/api/testing";
import { createAgencySearch } from "./agencySearch";
import { accountsResponse, debtorsResponse, documentsResponse, leasesResponse, mandantRow, mandantRowsResponse, mandantsEmptyResponse, partiesResponse, portfolioResponse, subAccountsResponse, tenanciesResponse } from "./responses.fixtures";

const TENANT = "01a26932-44d9-72d6-afdd-9c12eaa41585";
const LEASE = "01a26932-44d6-73c9-90d6-c27bfda17af6";
const UNIT = "01a26932-44d8-73c3-bcb4-7d8349877448";
const MANDANT = "01a26932-0000-7000-8000-0000000000aa";
const CONTACT = "01a26932-0000-7000-8000-0000000000bb";

const ACCOUNT = accountsResponse.data[0]?.id ?? "";

function setup(routes: Record<string, MockRoute> = {}, now = () => 0, accounting = false) {
  const api = mockApi({
    [`GET ${orgPath("/parties")}`]: { body: partiesResponse },
    [`GET ${orgPath("/leases/tenancies")}`]: { body: tenanciesResponse },
    [`GET ${orgPath("/mandates/mandants")}`]: { body: mandantsEmptyResponse },
    [`GET ${orgPath("/recovery/debtors")}`]: { body: debtorsResponse },
    [`GET ${orgPath("/reporting/portfolio")}`]: { body: portfolioResponse },
    [`GET ${orgPath("/reporting/mandants")}`]: { body: mandantRowsResponse },
    [`GET ${orgPath("/reporting/tenants")}`]: { body: { data: [], meta: { total: 14 } } },
    [`GET ${orgPath("/reporting/documents")}`]: { body: documentsResponse },
    [`GET ${orgPath("/accounting/accounts")}`]: { body: accountsResponse },
    [`GET ${orgPath(`/accounting/accounts/${ACCOUNT}/parties`)}`]: { body: subAccountsResponse },
    [`GET ${orgPath("/leases")}`]: { body: leasesResponse },
    ...routes,
  });
  return { ...api, search: createAgencySearch(api.client, ORG, now, { accounting, photoUrl: (path) => `https://api.test${path}` }) };
}

const group = (outcome: Awaited<ReturnType<ReturnType<typeof createAgencySearch>>>, id: string) => outcome.groups.find((candidate) => candidate.id === id)?.hits ?? [];

describe("recherche de l’agence dans les données", () => {
  it("retrouve le locataire, sa dette, son bien et son bail avec les liens de leurs fiches", async () => {
    const { search, callsTo } = setup();

    const outcome = await search("  Pelletier ");

    expect(outcome.failed).toEqual([]);
    expect(group(outcome, "locataires")).toEqual([
      { id: TENANT, label: "Patrick Pelletier", detail: "Locataire · LOT-30522, 5 rue Vendôme, 69006 Lyon · bail BL-2026-97008", meta: expect.stringMatching(/^2\s100\s€ dus$/) as string, href: `/locataires/${TENANT}` },
    ]);
    const [dette] = group(outcome, "dettes");
    expect(group(outcome, "dettes")).toHaveLength(1);
    expect(dette).toMatchObject({ id: TENANT, label: "Dette de Patrick Pelletier", detail: "Plus ancienne échéance le 05/09/2026 · 72 jours de retard", href: `/locataires/${TENANT}` });
    expect(dette?.meta).toMatch(/^2\s100\s€$/);
    expect(group(outcome, "biens")).toEqual([{ id: UNIT, label: "LOT-30522", detail: "5 rue Vendôme, 69006 Lyon · Appartement · SCI Richard", image: expect.stringContaining(`/units/${UNIT}/photos/`) as string, href: `/biens/${UNIT}` }]);
    expect(group(outcome, "baux")).toEqual([{ id: LEASE, label: "Bail BL-2026-97008", detail: "Patrick Pelletier · LOT-30522 · Résidence Richard", href: `/baux/${LEASE}` }]);

    const parties = callsTo("GET", orgPath("/parties"))[0];
    expect(parties?.search.get("q")).toBe("Pelletier");
    expect(parties?.search.get("per_page")).toBe("8");
    expect(callsTo("GET", orgPath("/leases/tenancies"))[0]?.search.get("parties[0]")).toBe(TENANT);
  });

  it("range un mandant et un simple contact dans leur groupe, et écarte les fiches anonymisées", async () => {
    const parties = {
      ...partiesResponse,
      data: [
        { ...partiesResponse.data[0], id: MANDANT, display_name: "Claire Pelletier" },
        { ...partiesResponse.data[0], id: CONTACT, kind: "company", display_name: "Pelletier Plomberie" },
        { ...partiesResponse.data[0], id: "01a26932-0000-7000-8000-0000000000cc", display_name: "Anonyme", is_anonymized: true },
      ],
    };
    const { search, callsTo } = setup({
      [`GET ${orgPath("/parties")}`]: { body: parties },
      [`GET ${orgPath("/leases/tenancies")}`]: { body: { data: [] } },
      [`GET ${orgPath("/mandates/mandants")}`]: { body: { data: [mandantRow(MANDANT, "Claire Pelletier")] } },
    });

    const outcome = await search("Pelletier");

    expect(group(outcome, "locataires")).toEqual([]);
    expect(group(outcome, "mandants")).toEqual([{ id: MANDANT, label: "Claire Pelletier", detail: "Mandant · 2 lots · mandat M-2023-0071", href: `/mandants/${MANDANT}` }]);
    expect(group(outcome, "contacts")).toEqual([{ id: CONTACT, label: "Pelletier Plomberie", detail: "Contact · société", href: `/contacts/${CONTACT}` }]);
    expect(callsTo("GET", orgPath("/leases/tenancies"))[0]?.search.getAll("parties[2]")).toEqual([]);
  });

  it("ne présente pas un garant comme locataire", async () => {
    const [entree] = tenanciesResponse.data;
    if (!entree) throw new Error("Capture vide");
    const garant = { data: [{ ...entree, leases: entree.leases.map((lease) => ({ ...lease, role: "guarantor" })) }] };
    const { search } = setup({ [`GET ${orgPath("/leases/tenancies")}`]: { body: garant } });

    const outcome = await search("Pelletier");

    expect(group(outcome, "locataires")).toEqual([]);
    expect(group(outcome, "contacts").map((hit) => hit.id)).toEqual([TENANT]);
  });

  it("signale la catégorie en panne sans masquer les autres résultats", async () => {
    const { search } = setup({ [`GET ${orgPath("/recovery/debtors")}`]: { status: 429, body: { code: "too_many_requests" } } });

    const outcome = await search("Pelletier");

    expect(outcome.failed).toEqual(["Dettes"]);
    expect(group(outcome, "locataires")).toHaveLength(1);
    expect(outcome.groups.some((candidate) => candidate.id === "dettes")).toBe(false);
  });

  it("refuse une réponse dont la forme a changé plutôt que d’afficher un résultat faux", async () => {
    const { search } = setup({ [`GET ${orgPath("/reporting/portfolio")}`]: { body: { data: [{ unit: { id: UNIT } }] } } });

    expect((await search("LOT")).failed).toEqual(["Biens"]);
  });

  it("ne relit les dettes et les mandants qu’une fois par minute, frappe après frappe", async () => {
    let clock = 0;
    const { search, callsTo } = setup({}, () => clock);

    await search("Pel");
    await search("Pelle");
    expect(callsTo("GET", orgPath("/recovery/debtors"))).toHaveLength(1);
    expect(callsTo("GET", orgPath("/mandates/mandants"))).toHaveLength(1);

    clock = 61_000;
    await search("Pelletier");
    expect(callsTo("GET", orgPath("/recovery/debtors"))).toHaveLength(2);
  });

  it("ne garde pas en cache une lecture en échec", async () => {
    let failing = true;
    const { search, callsTo } = setup({
      [`GET ${orgPath("/recovery/debtors")}`]: () => (failing ? { status: 503, body: { code: "server_error" } } : { body: debtorsResponse }),
    });

    expect((await search("Pelletier")).failed).toEqual(["Dettes"]);
    failing = false;
    const outcome = await search("Pelletier");

    expect(outcome.failed).toEqual([]);
    expect(group(outcome, "dettes")).toHaveLength(1);
    expect(callsTo("GET", orgPath("/recovery/debtors"))).toHaveLength(2);
  });

  it("range les catégories dans l’ordre de la palette : locataires, dettes, biens, mandants, documents, baux, contacts", async () => {
    const { search } = setup();

    const outcome = await search("Pelletier");

    expect(outcome.groups.map((candidate) => candidate.id)).toEqual(["locataires", "dettes", "biens", "mandants", "documents", "baux", "contacts"]);
  });

  it("propose les actions du locataire trouvé, avec la relance seulement s’il doit de l’argent", async () => {
    const indebted = setup({}, () => 0, true);

    expect((await indebted.search("Pelletier")).actions?.map(({ label, href }) => [label, href])).toEqual([
      ["Enregistrer un paiement pour Patrick Pelletier", `/finances/encaissements/nouveau?bail=${LEASE}`],
      ["Envoyer une relance à Patrick Pelletier", `/finances/impayes/${LEASE}?locataire=${TENANT}`],
      ["Exporter le relevé de compte de Patrick Pelletier", `/finances/comptabilite/releve?bail=${LEASE}`],
    ]);

    const settled = setup({ [`GET ${orgPath("/recovery/debtors")}`]: { body: { data: [] } } });

    expect((await settled.search("Pelletier")).actions?.map((action) => action.id)).toEqual(["paiement-locataire"]);
  });

  it("cherche dans le grand livre pour les rôles comptables, et seulement pour eux", async () => {
    const accountant = setup({}, () => 0, true);
    const outcome = await accountant.search("Pelletier");
    const [ecritures] = outcome.groups.filter((candidate) => candidate.id === "ecritures");

    expect(ecritures?.chip).toEqual({ label: "Écritures", count: 3 });
    expect(ecritures?.hits[0]?.label).toBe("411 · Patrick Pelletier");
    expect(ecritures?.hits[0]?.detail).toMatch(/^3 écritures · solde 450\s€ débiteur$/);
    expect(ecritures?.hits[0]?.href).toBe(`/finances/comptabilite/grand-livre?compte=${ACCOUNT}`);
    expect(accountant.callsTo("GET", orgPath(`/accounting/accounts/${ACCOUNT}/parties`))[0]?.search.get("currency")).toBe("EUR");

    const manager = setup();
    await manager.search("Pelletier");
    expect(manager.callsTo("GET", orgPath("/accounting/accounts"))).toHaveLength(0);
  });

  it("trouve les documents par leur nom ou leur rattachement", async () => {
    const { search } = setup();

    expect(group(await search("Pelletier"), "documents")).toEqual([
      { id: documentsResponse.data[0]?.id ?? "", label: "Bail Pelletier.pdf", detail: "Bail BL-2026-97008 · classé le 02/01/2026", href: "/documents" },
    ]);
  });

  it("annonce le périmètre réellement cherché, sans la partie refusée", async () => {
    expect(await setup({}, () => 0, true).search.summary?.()).toBe("Recherche dans 14 biens, 14 locataires, 6 mandants et le grand livre");

    const refused = setup({ [`GET ${orgPath("/reporting/mandants")}`]: { status: 403, body: { code: "forbidden" } } });

    expect(await refused.search.summary?.()).toBe("Recherche dans 14 biens et 14 locataires");
  });
});
