import type { Query } from "@eguardimmo/api";
import type { SavedViewFilters } from "@eguardimmo/shell";
import { z } from "zod";
import { addDays, addMonths, toIso, parseDay } from "@/lib/dates";
import { leaseStateSchema, lettingSchema } from "../api/schemas";

export const LEASE_VIEWS = ["running", "late", "notice", "to_revise", "ended", "upcoming", "draft", "archived"] as const;

export const LEASE_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "reference", label: "Référence" },
  { value: "tenant", label: "Locataire" },
  { value: "address", label: "Adresse" },
];

export const END_WINDOWS = ["30j", "60j", "90j", "6m", "annee"] as const;

const filtersSchema = z.object({
  view: z.enum(LEASE_VIEWS).catch("running"),
  q: z.string().max(100).catch(""),
  searchIn: z.enum(["all", "reference", "tenant", "address"]).catch("all"),
  letting: z.union([z.literal(""), lettingSchema]).catch(""),
  state: z.union([z.literal(""), leaseStateSchema]).catch(""),
  end: z.enum(["", ...END_WINDOWS]).catch(""),
  mandant: z.string().catch(""),
  tenant: z.string().catch(""),
  property: z.string().catch(""),
  sort: z.enum(["reference", "tenant", "unit", "rent", "start", "end", "debt"]).catch("end"),
  direction: z.enum(["asc", "desc"]).catch("asc"),
  perPage: z.union([z.literal(25), z.literal(50), z.literal(100)]).catch(25),
});

export type LeaseFilters = z.infer<typeof filtersSchema>;
export type LeaseSort = LeaseFilters["sort"];

export const readLeaseFilters = (saved: SavedViewFilters): LeaseFilters => filtersSchema.parse(saved);

export const DEFAULT_LEASE_FILTERS: LeaseFilters = readLeaseFilters({});

export function endWindowChoices(todayIso: string): { value: (typeof END_WINDOWS)[number]; label: string }[] {
  return [
    { value: "30j", label: "Dans les 30 jours" },
    { value: "60j", label: "Dans les 60 jours" },
    { value: "90j", label: "Dans les 90 jours" },
    { value: "6m", label: "Dans les 6 mois" },
    { value: "annee", label: `En ${String(parseDay(todayIso).year)}` },
  ];
}

function endBounds(end: LeaseFilters["end"], todayIso: string): { end_from?: string; end_to?: string } {
  if (end === "") return {};
  if (end === "annee") {
    const { year } = parseDay(todayIso);
    return { end_from: toIso(year, 1, 1), end_to: toIso(year, 12, 31) };
  }
  return { end_from: todayIso, end_to: end === "6m" ? addMonths(todayIso, 6) : addDays(todayIso, Number(end.slice(0, -1))) };
}

export function leaseQuery(filters: LeaseFilters, search: string, page: number, todayIso: string): Query {
  return {
    view: filters.view,
    ...(search.trim() === "" ? {} : { q: search.trim(), search_in: filters.searchIn }),
    ...(filters.letting === "" ? {} : { letting: filters.letting }),
    ...(filters.state === "" ? {} : { state: filters.state }),
    ...endBounds(filters.end, todayIso),
    ...(filters.mandant === "" ? {} : { mandant: filters.mandant }),
    ...(filters.tenant === "" ? {} : { tenant: filters.tenant }),
    ...(filters.property === "" ? {} : { property: filters.property }),
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
