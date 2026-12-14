import { formatMoney } from "@/features/org/format";
import { matchesQuery } from "@/lib/text";
import type { LedgerLine } from "./ledgerSchemas";
import type { Journal } from "./schemas";

export type SearchIn = "all" | "label" | "reference" | "amount";
export type Movement = "debit" | "credit";
export type Lettering = "open" | "matched";

export const SEARCH_IN: readonly { value: SearchIn; label: string }[] = [
  { value: "all", label: "Tout" },
  { value: "label", label: "Libellé" },
  { value: "reference", label: "Pièce" },
  { value: "amount", label: "Montant" },
];

export const MOVEMENT_LABELS: Record<Movement, string> = { debit: "Débits", credit: "Crédits" };
export const LETTERING_LABELS: Record<Lettering, string> = { open: "Non lettré", matched: "Lettré" };

export interface AccountFilters {
  query: string;
  searchIn: SearchIn;
  movement: Movement | null;
  lettering: Lettering | null;
  journal: Journal | null;
}

export const NO_ACCOUNT_FILTERS: AccountFilters = { query: "", searchIn: "all", movement: null, lettering: null, journal: null };

function searched(line: LedgerLine, searchIn: SearchIn): string[] {
  const amounts = [line.debit, line.credit].filter((money) => money.amount !== 0).map((money) => formatMoney(money));
  if (searchIn === "label") return [line.label];
  if (searchIn === "reference") return [line.reference];
  return searchIn === "amount" ? amounts : [line.label, line.reference, ...amounts];
}

export function filterLines(lines: readonly LedgerLine[], filters: AccountFilters): LedgerLine[] {
  return lines.filter(
    (line) =>
      (filters.movement === null || line[filters.movement].amount !== 0) &&
      (filters.lettering === null || (filters.lettering === "matched") === (line.match !== null)) &&
      (filters.journal === null || line.journal === filters.journal) &&
      matchesQuery(filters.query, ...searched(line, filters.searchIn)),
  );
}
