import { z } from "zod";
import type { OverviewQuery } from "../queries";
import { savedDay, savedDirection, savedId, savedPerPage, savedText } from "../shared";

export const ONLINE_TABS = ["all", "paid", "processing", "failed"] as const;
const SEARCH_IN = ["all", "tenant", "property", "reference"] as const;
const METHODS = ["", "card", "direct_debit"] as const;
const STATES = ["", "paid", "processing", "failed", "cancelled"] as const;
const SORTS = ["date", "amount", "tenant"] as const;

export const ONLINE_METHOD_LABELS = { card: "Carte bancaire", direct_debit: "Prélèvement SEPA" };
export const ONLINE_METHOD_OPTIONS = [
  { value: "card", label: ONLINE_METHOD_LABELS.card },
  { value: "direct_debit", label: ONLINE_METHOD_LABELS.direct_debit },
];
export const ONLINE_STATE_OPTIONS = [
  { value: "paid", label: "Payé" },
  { value: "processing", label: "En cours" },
  { value: "failed", label: "Échoué" },
  { value: "cancelled", label: "Annulé ou expiré" },
];
export const ONLINE_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "tenant", label: "Locataire" },
  { value: "property", label: "Bien" },
  { value: "reference", label: "Référence du bail" },
];

const filtersSchema = z.object({
  tab: z.enum(ONLINE_TABS).catch("all"),
  q: savedText,
  searchIn: z.enum(SEARCH_IN).catch("all"),
  from: savedDay,
  to: savedDay,
  method: z.enum(METHODS).catch(""),
  state: z.enum(STATES).catch(""),
  property: savedId,
  sort: z.enum(SORTS).catch("date"),
  direction: savedDirection("desc"),
  perPage: savedPerPage,
});

export type OnlineFilters = z.infer<typeof filtersSchema>;

export const readOnlineFilters = (saved: Readonly<Record<string, unknown>>): OnlineFilters => filtersSchema.parse(saved);

export const invalidOnlineRange = ({ from, to }: Pick<OnlineFilters, "from" | "to">): boolean => from !== "" && to !== "" && to < from;

export function onlineQuery(filters: OnlineFilters, search: string, page: number): OverviewQuery {
  return {
    tab: filters.tab,
    q: search.trim() || undefined,
    in: filters.searchIn === "all" ? undefined : filters.searchIn,
    from: filters.from || undefined,
    to: invalidOnlineRange(filters) ? undefined : filters.to || undefined,
    method: filters.method || undefined,
    state: filters.state || undefined,
    property: filters.property || undefined,
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
