import type { Query } from "@eguardimmo/api";
import type { SavedViewFilters } from "@eguardimmo/shell";
import { z } from "zod";
import { addDays, parseDay, toIso } from "@/lib/dates";

export const INSPECTION_VIEWS = ["all", "signed", "unsigned"] as const;

export const INSPECTION_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "tenant", label: "Locataire" },
  { value: "property", label: "Bien" },
];

export const DATE_WINDOWS = ["30j", "90j", "annee"] as const;

const filtersSchema = z.object({
  view: z.enum(INSPECTION_VIEWS).catch("all"),
  q: z.string().max(100).catch(""),
  searchIn: z.enum(["all", "tenant", "property"]).catch("all"),
  kind: z.enum(["", "entry", "exit"]).catch(""),
  period: z.enum(["", ...DATE_WINDOWS]).catch(""),
  performedBy: z.enum(["", "parties", "agent", "bailiff"]).catch(""),
  property: z.string().catch(""),
  published: z.enum(["", "1", "0"]).catch(""),
  sort: z.enum(["date", "unit"]).catch("date"),
  direction: z.enum(["asc", "desc"]).catch("desc"),
  perPage: z.union([z.literal(25), z.literal(50), z.literal(100)]).catch(25),
});

export type InspectionFilters = z.infer<typeof filtersSchema>;

export const readInspectionFilters = (saved: SavedViewFilters): InspectionFilters => filtersSchema.parse(saved);

export const DEFAULT_INSPECTION_FILTERS: InspectionFilters = readInspectionFilters({});

export function periodChoices(todayIso: string): { value: (typeof DATE_WINDOWS)[number]; label: string }[] {
  return [
    { value: "30j", label: "30 derniers jours" },
    { value: "90j", label: "90 derniers jours" },
    { value: "annee", label: `En ${String(parseDay(todayIso).year)}` },
  ];
}

function periodBounds(period: InspectionFilters["period"], todayIso: string): { date_from?: string; date_to?: string } {
  if (period === "") return {};
  if (period === "annee") {
    const { year } = parseDay(todayIso);
    return { date_from: toIso(year, 1, 1), date_to: toIso(year, 12, 31) };
  }
  return { date_from: addDays(todayIso, -Number(period.slice(0, -1))), date_to: todayIso };
}

export function inspectionQuery(filters: InspectionFilters, search: string, page: number, todayIso: string, leaseId: string | null): Query {
  return {
    view: filters.view,
    ...(search.trim() === "" ? {} : { q: search.trim(), search_in: filters.searchIn }),
    ...(filters.kind === "" ? {} : { kind: filters.kind }),
    ...periodBounds(filters.period, todayIso),
    ...(filters.performedBy === "" ? {} : { performed_by: filters.performedBy }),
    ...(filters.property === "" ? {} : { property: filters.property }),
    ...(leaseId === null ? {} : { lease: leaseId }),
    ...(filters.published === "" ? {} : { published: filters.published }),
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
