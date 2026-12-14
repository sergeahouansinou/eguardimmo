import type { ApiClient } from "@eguardimmo/api";
import { normalizeSearchText } from "@eguardimmo/shell";
import type { DataSearch, QuickAction, SearchGroup, SearchHit } from "@eguardimmo/shell";
import type { z } from "zod";
import { agenceRoutes, bailHref, bienHref, locataireHref, mandantHref } from "@/espace/routes";
import { formatMoney } from "@/features/shared/money";
import { ledgerGroups } from "./ledgerSearch";
import { debtorsSchema, documentsSchema, leasesSchema, mandantRowsSchema, mandantsSchema, partiesSchema, portfolioSchema, tenanciesSchema } from "./schemas";
import { ITEMS_LIMIT, createGet, frenchDate, of, plural } from "./searchKit";
import type { Task } from "./searchKit";
import { searchSummary } from "./searchSummary";

export { UnexpectedSearchResponseError } from "./searchKit";

const PEOPLE_LIMIT = 8;
const SHARED_TTL_MS = 60_000;
const GROUP_ORDER = ["locataires", "dettes", "ecritures", "biens", "mandants", "documents", "baux", "contacts"];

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

const unitLabel = (unit: { reference: string; property: { name: string } } | null): string | null => (unit === null ? null : `${unit.reference} · ${unit.property.name}`);

type Portfolio = z.output<typeof portfolioSchema>["data"];
type Debtor = z.output<typeof debtorsSchema>["data"][number];

const addressText = (address: Portfolio[number]["unit"]["address"]): string => `${address.line1}, ${[address.postal_code, address.city].filter(Boolean).join(" ")}`;

interface Tenant {
  partyId: string;
  name: string;
  leaseId: string;
}

function tenantActions(tenant: Tenant, indebted: boolean, accounting: boolean): QuickAction[] {
  const { partyId, name, leaseId } = tenant;
  return [
    { id: "paiement-locataire", label: `Enregistrer un paiement pour ${name}`, detail: "Ouvre la saisie sur son bail", href: `${agenceRoutes.encaissementNew}?bail=${leaseId}` },
    ...(indebted
      ? [{ id: "relance-locataire", label: `Envoyer une relance à ${name}`, detail: "Ouvre la fiche de sa dette", href: `${agenceRoutes.impayes}/${leaseId}?locataire=${partyId}` }]
      : []),
    ...(accounting
      ? [{ id: "releve-locataire", label: `Exporter le relevé de compte ${of(name)}`, detail: "Depuis le relevé de son bail", href: `${agenceRoutes.comptabiliteReleve}?bail=${leaseId}` }]
      : []),
  ];
}

const rankOf = (groupId: string): number => {
  const index = GROUP_ORDER.indexOf(groupId);
  return index === -1 ? GROUP_ORDER.length : index;
};

export interface AgencySearchOptions {
  accounting?: boolean;
  photoUrl?: (path: string) => string;
}

export function createAgencySearch(client: ApiClient, organizationId: string, now: () => number = Date.now, { accounting = false, photoUrl }: AgencySearchOptions = {}): DataSearch {
  const get = createGet(client, organizationId);
  const mandants = cached(() => get(mandantsSchema, "/mandates/mandants", { limit: 200 }), now);
  const debtors = cached(() => get(debtorsSchema, "/recovery/debtors"), now);
  const summary = cached(() => searchSummary(get, accounting), now);

  const people = async (term: string, portfolio: Promise<Portfolio>, owed: Promise<Map<string, Debtor>>, found: Tenant[]): Promise<SearchGroup[]> => {
    const parties = (await get(partiesSchema, "/parties", { q: term, per_page: PEOPLE_LIMIT })).data.filter((party) => !party.is_anonymized);
    if (parties.length === 0) return [];
    const [tenancies, owners, debts, rows] = await Promise.all([
      get(tenanciesSchema, "/leases/tenancies", Object.fromEntries(parties.map((party, index) => [`parties[${String(index)}]`, party.id]))),
      mandants(),
      owed,
      portfolio.catch((): Portfolio => []),
    ]);
    const leasesOf = new Map(tenancies.data.map((entry) => [entry.party.id, entry.leases.filter((lease) => lease.role === "tenant")]));
    const mandantOf = new Map(owners.data.map((mandant) => [mandant.party_id, mandant]));
    const addressOf = new Map(rows.map((row) => [row.unit.id, addressText(row.unit.address)]));
    const details = parties.some((party) => mandantOf.has(party.id))
      ? await get(mandantRowsSchema, "/reporting/mandants", { q: term, per_page: PEOPLE_LIMIT }).catch(() => ({ data: [] }))
      : { data: [] };
    const detailOf = new Map(details.data.map((row) => [row.mandant.id, row]));
    const tenants: SearchHit[] = [];
    const owned: SearchHit[] = [];
    const contacts: SearchHit[] = [];
    for (const party of parties) {
      const leases = leasesOf.get(party.id) ?? [];
      const mandant = mandantOf.get(party.id);
      const [first] = leases;
      if (first) {
        const unit = first.main_unit;
        const address = unit === null ? undefined : addressOf.get(unit.id);
        const place = unit === null ? null : address === undefined ? unitLabel(unit) : `${unit.reference}, ${address}`;
        const debt = debts.get(party.id);
        tenants.push({
          id: party.id,
          label: party.display_name,
          detail: ["Locataire", place, `bail ${first.reference}`].filter(Boolean).join(" · "),
          ...(debt ? { meta: `${formatMoney(debt.outstanding.amount, debt.outstanding.currency)} dus` } : {}),
          href: locataireHref(party.id),
        });
        found.push({ partyId: party.id, name: party.display_name, leaseId: first.id });
      }
      if (mandant) {
        const detail = detailOf.get(party.id);
        const facts = detail
          ? [plural(detail.unit_count, "lot", "lots"), `mandat ${detail.mandate.reference}`]
          : [plural(mandant.mandate_count, "mandat", "mandats")];
        owned.push({ id: party.id, label: party.display_name, detail: ["Mandant", ...facts].join(" · "), href: mandantHref(party.id) });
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

  const debtGroup = async (term: string, list: ReturnType<typeof debtors>): Promise<SearchGroup[]> => {
    const needle = normalizeSearchText(term);
    const hits = (await list).data
      .filter((debtor) => debtor.party.name !== null && normalizeSearchText(debtor.party.name).includes(needle))
      .slice(0, ITEMS_LIMIT)
      .map((debtor) => ({
        id: debtor.party.id,
        label: `Dette ${of(debtor.party.name ?? "")}`,
        detail: `Plus ancienne échéance le ${frenchDate(debtor.oldest_due_date)} · ${plural(debtor.days_overdue, "jour", "jours")} de retard`,
        meta: formatMoney(debtor.outstanding.amount, debtor.outstanding.currency),
        href: locataireHref(debtor.party.id),
      }));
    return [{ id: "dettes", label: "Dettes", hits }];
  };

  const units = async (portfolio: Promise<Portfolio>): Promise<SearchGroup[]> => {
    const hits = (await portfolio).slice(0, ITEMS_LIMIT).map(({ unit, mandate }) => ({
      id: unit.id,
      label: unit.reference,
      detail: [addressText(unit.address), unit.unit_type?.label, mandate?.mandant.display_name].filter(Boolean).join(" · "),
      ...(unit.cover_photo_id !== null && photoUrl ? { image: photoUrl(`/api/v1/org/${encodeURIComponent(organizationId)}/units/${unit.id}/photos/${unit.cover_photo_id}/file`) } : {}),
      href: bienHref(unit.id),
    }));
    return [{ id: "biens", label: "Biens", hits }];
  };

  const documents = async (term: string): Promise<SearchGroup[]> => {
    const hits = (await get(documentsSchema, "/reporting/documents", { q: term, per_page: ITEMS_LIMIT })).data.map((document) => ({
      id: document.id,
      label: document.file.name,
      detail: [document.subject?.label, `classé le ${frenchDate(document.created_at)}`].filter(Boolean).join(" · "),
      href: agenceRoutes.documents,
    }));
    return [{ id: "documents", label: "Documents", hits }];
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

  const search: DataSearch = async (query) => {
    const term = query.trim();
    const portfolio = get(portfolioSchema, "/reporting/portfolio", { q: term, per_page: PEOPLE_LIMIT }).then((page) => page.data);
    portfolio.catch(() => undefined);
    const list = debtors();
    const owed = list.then(
      (debts) => new Map(debts.data.map((debtor) => [debtor.party.id, debtor])),
      () => new Map<string, Debtor>(),
    );
    const tenants: Tenant[] = [];
    const tasks: Task[] = [
      { label: "Dettes", run: () => debtGroup(term, list) },
      { label: "Locataires et mandants", run: () => people(term, portfolio, owed, tenants) },
      { label: "Biens", run: () => units(portfolio) },
      { label: "Baux", run: () => leases(term) },
      { label: "Documents", run: () => documents(term) },
      ...(accounting ? [{ label: "Grand livre", run: () => ledgerGroups(get, term) }] : []),
    ];
    const settled = await Promise.allSettled(tasks.map((task) => task.run()));
    const [first] = tenants;
    const indebted = first !== undefined && (await owed).has(first.partyId);
    return {
      groups: settled.flatMap((result) => (result.status === "fulfilled" ? result.value : [])).sort((a, b) => rankOf(a.id) - rankOf(b.id)),
      failed: tasks.filter((_, index) => settled[index]?.status === "rejected").map((task) => task.label),
      ...(first ? { actions: tenantActions(first, indebted, accounting) } : {}),
    };
  };

  return Object.assign(search, { summary });
}
