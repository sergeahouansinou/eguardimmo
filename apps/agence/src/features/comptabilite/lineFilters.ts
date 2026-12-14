import { z } from "zod";
import { currencyOf, parseAmount } from "@/lib/currency";
import type { LinesQuery } from "./api/source";
import { JOURNAL_LABELS } from "./labels";
import { JOURNALS } from "./schemas";
import type { Account, Journal } from "./schemas";

export const LINE_SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "label", label: "Libellé" },
  { value: "reference", label: "Pièce" },
  { value: "account", label: "Compte" },
  { value: "party", label: "Tiers" },
  { value: "amount", label: "Montant" },
] as const;

const text = z.string().max(100).catch("");

const filtersSchema = z.object({
  q: text,
  searchIn: z.enum(["all", "label", "reference", "account", "party", "amount"]).catch("all"),
  account: text,
  party: text,
  lease: text,
  from: z.string().regex(/^(\d{4}-\d{2}-\d{2})?$/).catch(""),
  to: z.string().regex(/^(\d{4}-\d{2}-\d{2})?$/).catch(""),
  journals: z.array(z.enum(JOURNALS)).catch([]),
  lettering: z.enum(["all", "open", "matched"]).catch("all"),
  side: z.enum(["", "debit", "credit"]).catch(""),
  amountMin: text,
  amountMax: text,
  debtorsOnly: z.boolean().catch(false),
  currency: z.string().regex(/^([A-Z]{3})?$/).catch(""),
});

export type LineFilters = z.output<typeof filtersSchema>;

export const EMPTY_LINE_FILTERS: LineFilters = filtersSchema.parse({});

export const readLineFilters = (raw: unknown): LineFilters => filtersSchema.parse(raw);

export const savedLineFilters = (filters: LineFilters): Record<string, string | boolean | string[]> => ({ ...filters });

export const periodError = (from: string, to: string): string | undefined => (from !== "" && to !== "" && to < from ? "La date de fin précède la date de début." : undefined);

export function defaultCurrency(accounts: readonly Account[] | undefined): string {
  return accounts?.flatMap((account) => account.balances)[0]?.currency ?? "EUR";
}

export function currenciesOf(accounts: readonly Account[] | undefined): string[] {
  return [...new Set(["EUR", "XOF", ...(accounts ?? []).flatMap((account) => account.balances.map((balance) => balance.currency))])];
}

function minor(value: string, currency: string): number | undefined {
  const known = currencyOf(currency);
  return value.trim() === "" || known === undefined ? undefined : (parseAmount(value, known) ?? undefined);
}

export function linesQuery(filters: LineFilters, options: { currency: string; search: string; page: number; perPage: number; order?: "date" | "party" }): LinesQuery {
  const invalid = periodError(filters.from, filters.to) !== undefined;
  const q = options.search.trim();
  return {
    currency: options.currency,
    order: options.order ?? "date",
    account: filters.account || undefined,
    party: filters.party || undefined,
    lease: filters.lease || undefined,
    from: invalid ? undefined : filters.from || undefined,
    to: invalid ? undefined : filters.to || undefined,
    journals: filters.journals,
    lettering: filters.lettering === "all" ? undefined : filters.lettering,
    side: filters.side || undefined,
    amountMin: minor(filters.amountMin, options.currency),
    amountMax: minor(filters.amountMax, options.currency),
    q: q === "" ? undefined : q,
    searchIn: filters.searchIn,
    debtorsOnly: filters.account !== "" && filters.debtorsOnly,
    page: options.page,
    perPage: options.perPage,
  };
}

export const journalOptions = (journals: readonly Journal[]) => journals.map((journal) => ({ value: journal, label: JOURNAL_LABELS[journal] }));
