import type { SortDirection } from "@eguardimmo/gestion";
import { z } from "zod";
import { KINDS } from "./schemas";
import type { Kind } from "./schemas";

export const OVERVIEW_VIEWS = ["all", "published", "draft", "archived"] as const;
export const OVERVIEW_SORTS = ["created_at", "title", "price_minor"] as const;
export type OverviewSort = (typeof OVERVIEW_SORTS)[number];

export interface OverviewCriteria {
  view: (typeof OVERVIEW_VIEWS)[number];
  kind: Kind | null;
  city: string | null;
  priceMin: number | null;
  priceMax: number | null;
  search: string;
  sort: OverviewSort;
  direction: SortDirection;
}

export const DEFAULT_OVERVIEW_CRITERIA: OverviewCriteria = {
  view: "all",
  kind: null,
  city: null,
  priceMin: null,
  priceMax: null,
  search: "",
  sort: "created_at",
  direction: "desc",
};

const minor = z.number().int().nonnegative().nullable().catch(null);

const savedSchema = z.object({
  view: z.enum(OVERVIEW_VIEWS).catch("all"),
  kind: z.enum(KINDS).nullable().catch(null),
  city: z.string().nullable().catch(null),
  priceMin: minor,
  priceMax: minor,
  search: z.string().catch(""),
  sort: z.enum(OVERVIEW_SORTS).catch("created_at"),
  direction: z.enum(["asc", "desc"]).catch("desc"),
});

export const overviewCriteriaFromSaved = (saved: Readonly<Record<string, unknown>>): OverviewCriteria => savedSchema.parse(saved);

export function overviewQuery(criteria: OverviewCriteria) {
  const q = criteria.search.trim();
  return {
    view: criteria.view,
    kind: criteria.kind ?? undefined,
    city_id: criteria.city ?? undefined,
    price_min: criteria.priceMin ?? undefined,
    price_max: criteria.priceMax ?? undefined,
    q: q === "" ? undefined : q,
    sort: criteria.sort,
    direction: criteria.direction,
  };
}

export const hasOverviewFilters = (criteria: OverviewCriteria): boolean =>
  criteria.kind !== null || criteria.city !== null || criteria.priceMin !== null || criteria.priceMax !== null || criteria.search.trim() !== "";
