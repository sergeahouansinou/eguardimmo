import type { Query } from "@eguardimmo/api";
import type { SavedViewFilters } from "@eguardimmo/shell";
import { z } from "zod";
import { EXPIRY_VALUES, expiryBounds } from "../api/listState";
import { mandateStateSchema } from "../api/reportingSchemas";

export const MANDATE_VIEWS = ["active", "renewal", "ended", "draft", "requests", "archived"] as const;
export type MandateView = (typeof MANDATE_VIEWS)[number];

export const VIEW_OF_SEGMENT: Readonly<Record<string, MandateView>> = {
  actifs: "active",
  a_renouveler: "renewal",
  termines: "ended",
  brouillons: "draft",
  demandes: "requests",
  archives: "archived",
};

export const MANDATE_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "reference", label: "Numéro" },
  { value: "mandant", label: "Mandant" },
  { value: "address", label: "Adresse" },
];

const filtersSchema = z.object({
  view: z.enum(MANDATE_VIEWS).catch("active"),
  q: z.string().max(100).catch(""),
  searchIn: z.enum(["all", "reference", "mandant", "address"]).catch("all"),
  state: z.union([z.literal(""), mandateStateSchema]).catch(""),
  mandant: z.union([z.literal(""), z.guid()]).catch(""),
  expiry: z.enum(EXPIRY_VALUES).catch(""),
  feeKind: z.enum(["", "percentage", "flat"]).catch(""),
  city: z.string().catch(""),
  sort: z.enum(["reference", "mandant", "units", "end_date"]).catch("end_date"),
  direction: z.enum(["asc", "desc"]).catch("asc"),
  perPage: z.union([z.literal(25), z.literal(50), z.literal(100)]).catch(25),
});

export type MandateFilters = z.infer<typeof filtersSchema>;

export const readMandateFilters = (saved: SavedViewFilters): MandateFilters => filtersSchema.parse(saved);

export const isListView = (view: MandateView): boolean => view !== "requests" && view !== "archived";

export function mandateQuery(filters: MandateFilters, search: string, page: number, todayIso: string): Query {
  return {
    view: isListView(filters.view) ? filters.view : "active",
    ...(search.trim() === "" ? {} : { q: search.trim(), search_in: filters.searchIn }),
    ...(filters.state === "" ? {} : { state: filters.state }),
    ...(filters.mandant === "" ? {} : { mandant: filters.mandant }),
    ...expiryBounds(filters.expiry, todayIso),
    ...(filters.feeKind === "" ? {} : { fee_kind: filters.feeKind }),
    ...(filters.city === "" ? {} : { city: filters.city }),
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
