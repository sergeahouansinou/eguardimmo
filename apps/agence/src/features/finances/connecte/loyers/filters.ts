import { z } from "zod";
import type { OverviewQuery } from "../queries";
import { savedDirection, savedId, savedPerPage, savedText } from "../shared";

export const RENT_TABS = ["all", "unpaid", "receipts_pending"] as const;
const SEARCH_IN = ["all", "tenant", "property", "lease"] as const;
const STATUSES = ["", "upcoming", "issued", "partially_paid", "paid", "overdue"] as const;
const LETTINGS = ["", "furnished", "unfurnished"] as const;
const SORTS = ["due_date", "tenant", "total", "outstanding"] as const;

export const RENT_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "tenant", label: "Locataire" },
  { value: "property", label: "Bien" },
  { value: "lease", label: "Bail" },
];

export const STATUS_OPTIONS = [
  { value: "paid", label: "Payé" },
  { value: "overdue", label: "Impayé" },
  { value: "partially_paid", label: "Partiel" },
  { value: "issued", label: "Appelé" },
  { value: "upcoming", label: "À venir" },
];

export const LETTING_LABEL: Readonly<Record<string, string>> = { furnished: "Meublé", unfurnished: "Nu" };

const filtersSchema = z.object({
  month: z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/).catch(""),
  tab: z.enum(RENT_TABS).catch("all"),
  q: savedText,
  searchIn: z.enum(SEARCH_IN).catch("all"),
  status: z.enum(STATUSES).catch(""),
  letting: z.enum(LETTINGS).catch(""),
  mandant: savedId,
  property: savedId,
  sort: z.enum(SORTS).catch("due_date"),
  direction: savedDirection("asc"),
  perPage: savedPerPage,
});

export type RentFilters = z.infer<typeof filtersSchema>;

export function readRentFilters(saved: Readonly<Record<string, unknown>>, todayIso: string): RentFilters {
  const filters = filtersSchema.parse(saved);
  return { ...filters, month: filters.month || todayIso.slice(0, 7) };
}

export function rentQuery(filters: RentFilters, search: string, page: number): OverviewQuery {
  return {
    month: filters.month,
    tab: filters.tab,
    q: search.trim() || undefined,
    in: filters.searchIn === "all" ? undefined : filters.searchIn,
    status: filters.status || undefined,
    letting_kind: filters.letting || undefined,
    mandant: filters.mandant || undefined,
    property: filters.property || undefined,
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
