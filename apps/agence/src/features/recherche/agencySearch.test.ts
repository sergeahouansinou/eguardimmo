import { describe, expect, it } from "vitest";
import { ORG, mockApi, orgPath } from "../portefeuille/api/testing";
import type { MockRoute } from "../portefeuille/api/testing";
import { createAgencySearch } from "./agencySearch";
import { debtorsResponse, leasesResponse, mandantRow, mandantsEmptyResponse, partiesResponse, tenanciesResponse, unitsResponse } from "./responses.fixtures";

const TENANT = "01a26932-44d9-72d6-afdd-9c12eaa41585";
const LEASE = "01a26932-44d6-73c9-90d6-c27bfda17af6";
const UNIT = "01a26932-44d8-73c3-bcb4-7d8349877448";
const MANDANT = "01a26932-0000-7000-8000-0000000000aa";
const CONTACT = "01a26932-0000-7000-8000-0000000000bb";

function setup(routes: Record<string, MockRoute> = {}, now = () => 0) {
  const api = mockApi({
    [`GET ${orgPath("/parties")}`]: { body: partiesResponse },
    [`GET ${orgPath("/leases/tenancies")}`]: { body: tenanciesResponse },
    [`GET ${orgPath("/mandates/mandants")}`]: { body: mandantsEmptyResponse },
    [`GET ${orgPath("/recovery/debtors")}`]: { body: debtorsResponse },
    [`GET ${orgPath("/units")}`]: { body: unitsResponse },
    [`GET ${orgPath("/leases")}`]: { body: leasesResponse },
    ...routes,
  });
  return { ...api, search: createAgencySearch(api.client, ORG, now) };
}

const group = (outcome: Awaited<ReturnType<ReturnType<typeof createAgencySearch>>>, id: string) => outcome.groups.find((candidate) => candidate.id === id)?.hits ?? [];

describe("recherche de l’agence dans les données", () => {
  it("retrouve le locataire, sa dette, son bien et son bail avec les liens de leurs fiches", async () => {
    const { search, callsTo } = setup();

    const outcome = await search("  Pelletier ");

    expect(outcome.failed).toEqual([]);
    expect(group(outcome, "locataires")).toEqual([
      { id: TENANT, label: "Patrick Pelletier", detail: "Locataire · bail BL-2026-97008 · LOT-30522 · Résidence Richard", href: `/locataires/${TENANT}` },
    ]);
    const [dette] = group(outcome, "dettes");
    expect(group(outcome, "dettes")).toHaveLength(1);
    expect(dette).toMatchObject({ id: TENANT, label: "Dette de Patrick Pelletier", detail: "Plus ancienne échéance le 05/09/2026 · 72 jours de retard", href: `/locataires/${TENANT}` });
    expect(dette?.meta).toMatch(/^2\s100\s€$/);
    expect(group(outcome, "biens")).toEqual([{ id: UNIT, label: "LOT-30522", detail: "Appartement · Résidence Richard", href: `/biens/${UNIT}` }]);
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
    expect(group(outcome, "mandants")).toEqual([{ id: MANDANT, label: "Claire Pelletier", detail: "Mandant · 2 mandats", href: `/mandants/${MANDANT}` }]);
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
    const { search } = setup({ [`GET ${orgPath("/units")}`]: { body: { data: [{ id: UNIT }] } } });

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

  it("range les catégories dans l’ordre de la palette : locataires, dettes, biens, mandants, baux, contacts", async () => {
    const { search } = setup();

    const outcome = await search("Pelletier");

    expect(outcome.groups.map((candidate) => candidate.id)).toEqual(["locataires", "dettes", "biens", "mandants", "baux", "contacts"]);
  });
});
