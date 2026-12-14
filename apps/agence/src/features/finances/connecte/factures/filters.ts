import { z } from "zod";
import type { OverviewQuery } from "../queries";
import { savedDay, savedDirection, savedId, savedMinor, savedPerPage, savedText } from "../shared";

export const INVOICE_TABS = ["all", "draft", "sent", "overdue", "paid"] as const;
const SEARCH_IN = ["all", "number", "party", "subject"] as const;
const STATES = ["", "draft", "sent", "overdue", "paid", "cancelled", "credit_note"] as const;
const SORTS = ["issued_on", "due_on", "total", "party", "number"] as const;

export const INVOICE_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "number", label: "Numéro" },
  { value: "party", label: "Mandant" },
  { value: "subject", label: "Objet" },
];

export const INVOICE_STATE_OPTIONS = [
  { value: "draft", label: "Brouillon" },
  { value: "sent", label: "Émise" },
  { value: "overdue", label: "En retard" },
  { value: "paid", label: "Réglée" },
  { value: "cancelled", label: "Annulée" },
  { value: "credit_note", label: "Avoir" },
];

const filtersSchema = z.object({
  tab: z.enum(INVOICE_TABS).catch("all"),
  q: savedText,
  searchIn: z.enum(SEARCH_IN).catch("all"),
  from: savedDay,
  to: savedDay,
  party: savedId,
  state: z.enum(STATES).catch(""),
  amountMin: savedMinor,
  amountMax: savedMinor,
  sort: z.enum(SORTS).catch("issued_on"),
  direction: savedDirection("desc"),
  perPage: savedPerPage,
});

export type InvoiceFilters = z.infer<typeof filtersSchema>;

export const readInvoiceFilters = (saved: Readonly<Record<string, unknown>>): InvoiceFilters => filtersSchema.parse(saved);

export const invalidRange = (filters: Pick<InvoiceFilters, "from" | "to">): boolean => filters.from !== "" && filters.to !== "" && filters.to < filters.from;

export function invoiceQuery(filters: InvoiceFilters, search: string, page: number): OverviewQuery {
  return {
    tab: filters.tab,
    q: search.trim() || undefined,
    in: filters.searchIn === "all" ? undefined : filters.searchIn,
    from: filters.from || undefined,
    to: invalidRange(filters) ? undefined : filters.to || undefined,
    party: filters.party || undefined,
    state: filters.state || undefined,
    amount_min: filters.amountMin ?? undefined,
    amount_max: filters.amountMax ?? undefined,
    sort: filters.sort,
    direction: filters.direction,
    page,
    per_page: filters.perPage,
  };
}
