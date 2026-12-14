import type { Query } from "@eguardimmo/api";
import type { SavedViewFilters } from "@eguardimmo/shell";
import { z } from "zod";
import { EXPIRY_VALUES, expiryBounds } from "../api/listState";
import { mandantTypeSchema, mandateStateSchema } from "../api/reportingSchemas";

export const MANDANT_VIEWS = ["all", "active", "renewal", "no_iban", "archived"] as const;
export const MANDANT_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "name", label: "Nom" },
  { value: "email", label: "E-mail" },
  { value: "iban", label: "IBAN (4 derniers)" },
];

const filtersSchema = z.object({
  view: z.enum(MANDANT_VIEWS).catch("all"),
  q: z.string().max(100).catch(""),
  searchIn: z.enum(["all", "name", "email", "iban"]).catch("all"),
  type: z.union([z.literal(""), mandantTypeSchema]).catch(""),
  mandateState: z.union([z.literal(""), mandateStateSchema]).catch(""),
  expiry: z.enum(EXPIRY_VALUES).catch(""),
  city: z.string().catch(""),
  debt: z.enum(["", "1", "0"]).catch(""),
  sort: z.enum(["name", "monthly_rent", "payable", "end_date"]).catch("name"),
  direction: z.enum(["asc", "desc"]).catch("asc"),
  perPage: z.union([z.literal(25), z.literal(50), z.literal(100)]).catch(25),
});

export type MandantFilters = z.infer<typeof filtersSchema>;

export const readMandantFilters = (saved: SavedViewFilters): MandantFilters => filtersSchema.parse(saved);

export const DEFAULT_MANDANT_FILTERS: MandantFilters = readMandantFilters({});

export function mandantQuery(filters: MandantFilters, search: string, page: number, todayIso: string): Query {
  return {
    view: filters.view,
    ...(search.trim() === "" ? {} : { q: search.trim(), search_in: filters.searchIn }),
    ...(filters.type === "" ? {} : { type: filters.type }),
    ...(filters.mandateState === "" ? {} : { mandate_state: filters.mandateState }),
    ...expiryBounds(filters.expiry, todayIso),
    ...(filters.city === "" ? {} : { city: filters.city }),
    ...(filters.debt === "" ? {} : { with_debt: filters.debt }),
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
