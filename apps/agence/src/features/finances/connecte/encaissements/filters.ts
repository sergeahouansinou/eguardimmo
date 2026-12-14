import { z } from "zod";
import type { OverviewQuery } from "../queries";
import { savedDay, savedDirection, savedId, savedMinor, savedPerPage, savedText } from "../shared";
import { PERIOD_PRESETS, periodError, presetPeriod, previousPeriod } from "./period";
import type { Period } from "./period";

export const COLLECTION_TABS = ["received", "to_reconcile", "rejected"] as const;
export const METHODS = ["transfer", "cheque", "cash", "direct_debit", "card"] as const;
export type Method = (typeof METHODS)[number];
const SEARCH_IN = ["all", "tenant", "property", "reference"] as const;
const SORTS = ["date", "amount", "tenant", "mandant"] as const;

export const METHOD_LABELS: Readonly<Record<Method, string>> = { transfer: "Virement", cheque: "Chèque", cash: "Espèces", direct_debit: "Prélèvement", card: "Carte bancaire" };

export const COLLECTION_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "tenant", label: "Locataire" },
  { value: "property", label: "Bien" },
  { value: "reference", label: "Référence" },
];

const filtersSchema = z.object({
  preset: z.enum(PERIOD_PRESETS).catch("month"),
  from: savedDay,
  to: savedDay,
  compare: z.boolean().catch(false),
  tab: z.enum(COLLECTION_TABS).catch("received"),
  q: savedText,
  searchIn: z.enum(SEARCH_IN).catch("all"),
  methods: z.array(z.enum(METHODS)).catch([]),
  mandant: savedId,
  property: savedId,
  amountMin: savedMinor,
  amountMax: savedMinor,
  sort: z.enum(SORTS).catch("date"),
  direction: savedDirection("desc"),
  perPage: savedPerPage,
});

export type CollectionFilters = z.infer<typeof filtersSchema>;

export const isMethod = (value: unknown): value is Method => METHODS.some((method) => method === value);

export const readCollectionFilters = (saved: Readonly<Record<string, unknown>>): CollectionFilters => filtersSchema.parse(saved);

export function periodOf(filters: Pick<CollectionFilters, "preset" | "from" | "to">, todayIso: string): Period {
  if (filters.preset !== "custom") return presetPeriod(filters.preset, todayIso);
  const custom = { from: filters.from, to: filters.to };
  return periodError(custom) === null ? custom : presetPeriod("month", todayIso);
}

export function collectionQuery(filters: CollectionFilters, search: string, page: number, todayIso: string): OverviewQuery {
  const period = periodOf(filters, todayIso);
  const before = filters.compare ? previousPeriod(period) : null;
  return {
    from: period.from,
    to: period.to,
    compare_from: before?.from,
    compare_to: before?.to,
    tab: filters.tab,
    q: search.trim() || undefined,
    in: filters.searchIn === "all" ? undefined : filters.searchIn,
    method: filters.methods,
    mandant: filters.mandant || undefined,
    property: filters.property || undefined,
    amount_min: filters.amountMin ?? undefined,
    amount_max: filters.amountMax ?? undefined,
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
