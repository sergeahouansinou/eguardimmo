import type { Query } from "@eguardimmo/api";
import type { SavedViewFilters } from "@eguardimmo/shell";
import { z } from "zod";
import { addDays, parseDay, toIso } from "@/lib/dates";

export const NOTICE_VIEWS = ["current", "to_validate", "done"] as const;

export const NOTICE_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "tenant", label: "Locataire" },
  { value: "property", label: "Bien" },
];

export const DEPARTURE_WINDOWS = ["30j", "90j", "annee"] as const;

const filtersSchema = z.object({
  view: z.enum(NOTICE_VIEWS).catch("current"),
  requests: z.enum(["", "withdrawn", "closed"]).catch(""),
  q: z.string().max(100).catch(""),
  searchIn: z.enum(["all", "tenant", "property"]).catch("all"),
  departure: z.enum(["", ...DEPARTURE_WINDOWS]).catch(""),
  mandant: z.string().catch(""),
  property: z.string().catch(""),
  sort: z.enum(["departure", "received", "tenant"]).catch("departure"),
  direction: z.enum(["asc", "desc"]).catch("asc"),
  perPage: z.union([z.literal(25), z.literal(50), z.literal(100)]).catch(25),
});

export type NoticeFilters = z.infer<typeof filtersSchema>;

export const readNoticeFilters = (saved: SavedViewFilters): NoticeFilters => filtersSchema.parse(saved);

export const DEFAULT_NOTICE_FILTERS: NoticeFilters = readNoticeFilters({});

export function departureChoices(todayIso: string): { value: (typeof DEPARTURE_WINDOWS)[number]; label: string }[] {
  return [
    { value: "30j", label: "Dans les 30 jours" },
    { value: "90j", label: "Dans les 90 jours" },
    { value: "annee", label: `En ${String(parseDay(todayIso).year)}` },
  ];
}

function departureBounds(departure: NoticeFilters["departure"], todayIso: string): { departure_from?: string; departure_to?: string } {
  if (departure === "") return {};
  if (departure === "annee") {
    const { year } = parseDay(todayIso);
    return { departure_from: toIso(year, 1, 1), departure_to: toIso(year, 12, 31) };
  }
  return { departure_from: todayIso, departure_to: addDays(todayIso, Number(departure.slice(0, -1))) };
}

export function noticeQuery(filters: NoticeFilters, search: string, page: number, todayIso: string, leaseId: string | null): Query {
  return {
    view: filters.view,
    ...(search.trim() === "" ? {} : { q: search.trim(), search_in: filters.searchIn }),
    ...departureBounds(filters.departure, todayIso),
    ...(filters.mandant === "" ? {} : { mandant: filters.mandant }),
    ...(filters.property === "" ? {} : { property: filters.property }),
    ...(leaseId === null ? {} : { lease: leaseId }),
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
