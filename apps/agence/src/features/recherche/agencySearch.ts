import type { ApiClient } from "@eguardimmo/api";
import { normalizeSearchText } from "@eguardimmo/shell";
import type { DataSearch, SearchGroup, SearchHit } from "@eguardimmo/shell";
import type { z } from "zod";
import { agenceRoutes, bailHref, bienHref, locataireHref, mandantHref } from "@/espace/routes";
import { formatMoney } from "@/features/shared/money";
import { debtorsSchema, leasesSchema, mandantsSchema, partiesSchema, tenanciesSchema, unitsSchema } from "./schemas";

const PEOPLE_LIMIT = 8;
const ITEMS_LIMIT = 5;
const SHARED_TTL_MS = 60_000;
const GROUP_ORDER = ["locataires", "dettes", "biens", "mandants", "baux", "contacts"];

export class UnexpectedSearchResponseError extends Error {
  constructor() {
    super("Réponse inattendue de la recherche.");
    this.name = "UnexpectedSearchResponseError";
  }
}

function parse<S extends z.ZodType>(schema: S, payload: unknown): z.output<S> {
  const parsed = schema.safeParse(payload);
  if (!parsed.success) throw new UnexpectedSearchResponseError();
  return parsed.data;
}

function cached<T>(load: () => Promise<T>, now: () => number): () => Promise<T> {
  let entry: { at: number; value: Promise<T> } | null = null;
  return () => {
    if (entry === null || now() - entry.at > SHARED_TTL_MS) {
      const value = load();
      entry = { at: now(), value };
      value.catch(() => { entry = null; });
    }
    return entry.value;
  };
}

const days = (count: number): string => (count > 1 ? `${String(count)} jours` : `${String(count)} jour`);
const frenchDate = (iso: string): string => iso.split("-").reverse().join("/");
const unitLabel = (unit: { reference: string; property: { name: string } } | null): string | null => (unit === null ? null : `${unit.reference} · ${unit.property.name}`);

const rankOf = (groupId: string): number => {
  const index = GROUP_ORDER.indexOf(groupId);
  return index === -1 ? GROUP_ORDER.length : index;
};

interface Task {
  label: string;
  run: () => Promise<SearchGroup[]>;
}

export function createAgencySearch(client: ApiClient, organizationId: string, now: () => number = Date.now): DataSearch {
  const base = `/api/v1/org/${encodeURIComponent(organizationId)}`;
  const get = async <S extends z.ZodType>(schema: S, path: string, query?: Record<string, string | number>) => parse(schema, await client.get(`${base}${path}`, query));
  const mandants = cached(() => get(mandantsSchema, "/mandates/mandants", { limit: 200 }), now);
  const debtors = cached(() => get(debtorsSchema, "/recovery/debtors"), now);

  const people = async (term: string): Promise<SearchGroup[]> => {
    const parties = (await get(partiesSchema, "/parties", { q: term, per_page: PEOPLE_LIMIT })).data.filter((party) => !party.is_anonymized);
    if (parties.length === 0) return [];
    const [tenancies, owners] = await Promise.all([
      get(tenanciesSchema, "/leases/tenancies", Object.fromEntries(parties.map((party, index) => [`parties[${String(index)}]`, party.id]))),
      mandants(),
    ]);
    const leasesOf = new Map(tenancies.data.map((entry) => [entry.party.id, entry.leases.filter((lease) => lease.role === "tenant")]));
    const mandantOf = new Map(owners.data.map((mandant) => [mandant.party_id, mandant]));
    const tenants: SearchHit[] = [];
    const owned: SearchHit[] = [];
    const contacts: SearchHit[] = [];
    for (const party of parties) {
      const leases = leasesOf.get(party.id) ?? [];
      const mandant = mandantOf.get(party.id);
      if (leases.length > 0) {
        const [first] = leases;
        tenants.push({ id: party.id, label: party.display_name, detail: ["Locataire", first ? `bail ${first.reference}` : null, first ? unitLabel(first.main_unit) : null].filter(Boolean).join(" · "), href: locataireHref(party.id) });
      }
      if (mandant) {
        owned.push({ id: party.id, label: party.display_name, detail: `Mandant · ${String(mandant.mandate_count)} mandat${mandant.mandate_count > 1 ? "s" : ""}`, href: mandantHref(party.id) });
      }
      if (leases.length === 0 && !mandant) {
        contacts.push({ id: party.id, label: party.display_name, detail: party.kind === "company" ? "Contact · société" : "Contact", href: `${agenceRoutes.contacts}/${party.id}` });
      }
    }
    return [
      { id: "locataires", label: "Locataires", hits: tenants },
      { id: "mandants", label: "Mandants", hits: owned },
      { id: "contacts", label: "Contacts", hits: contacts },
    ];
  };

  const debts = async (term: string): Promise<SearchGroup[]> => {
    const needle = normalizeSearchText(term);
    const hits = (await debtors()).data
      .filter((debtor) => debtor.party.name !== null && normalizeSearchText(debtor.party.name).includes(needle))
      .slice(0, ITEMS_LIMIT)
      .map((debtor) => ({
        id: debtor.party.id,
        label: `Dette de ${debtor.party.name ?? ""}`,
        detail: `Plus ancienne échéance le ${frenchDate(debtor.oldest_due_date)} · ${days(debtor.days_overdue)} de retard`,
        meta: formatMoney(debtor.outstanding.amount, debtor.outstanding.currency),
        href: locataireHref(debtor.party.id),
      }));
    return [{ id: "dettes", label: "Dettes", hits }];
  };

  const units = async (term: string): Promise<SearchGroup[]> => {
    const hits = (await get(unitsSchema, "/units", { q: term, per_page: ITEMS_LIMIT })).data.map((unit) => ({
      id: unit.id,
      label: unit.reference,
      detail: [unit.unit_type?.label, unit.property.name].filter(Boolean).join(" · "),
      href: bienHref(unit.id),
    }));
    return [{ id: "biens", label: "Biens", hits }];
  };

  const leases = async (term: string): Promise<SearchGroup[]> => {
    const hits = (await get(leasesSchema, "/leases", { q: term, per_page: ITEMS_LIMIT })).data.map((lease) => ({
      id: lease.id,
      label: `Bail ${lease.reference}`,
      detail: [lease.tenants.map((tenant) => tenant.display_name).join(", "), unitLabel(lease.main_unit)].filter(Boolean).join(" · "),
      href: bailHref(lease.id),
    }));
    return [{ id: "baux", label: "Baux", hits }];
  };

  return async (query) => {
    const term = query.trim();
    const tasks: Task[] = [
      { label: "Dettes", run: () => debts(term) },
      { label: "Locataires et mandants", run: () => people(term) },
      { label: "Biens", run: () => units(term) },
      { label: "Baux", run: () => leases(term) },
    ];
    const settled = await Promise.allSettled(tasks.map((task) => task.run()));
    return {
      groups: settled.flatMap((result) => (result.status === "fulfilled" ? result.value : [])).sort((a, b) => rankOf(a.id) - rankOf(b.id)),
      failed: tasks.filter((_, index) => settled[index]?.status === "rejected").map((task) => task.label),
    };
  };
}
