import { formatMoney } from "@/features/org/format";
import type { Money } from "@/features/org/schemas";
import { matchesQuery } from "@/lib/text";
import type { Ledger, LedgerGroup, LedgerLine } from "./ledgerSchemas";
import type { Journal } from "./schemas";

export const LEDGER_PAGE_SIZE = 25;

export type LetteringFilter = "all" | "open" | "matched";

export interface LedgerFilters {
  query: string;
  journal: Journal | "";
  lettering: LetteringFilter;
  withBalanceOnly: boolean;
}

export const NO_FILTERS: LedgerFilters = { query: "", journal: "", lettering: "all", withBalanceOnly: false };

export function hasActiveFilters(filters: LedgerFilters): boolean {
  return filters.query.trim() !== "" || filters.journal !== "" || filters.lettering !== "all" || filters.withBalanceOnly;
}

function lineMatches(group: LedgerGroup, line: LedgerLine, filters: LedgerFilters): boolean {
  if (filters.journal !== "" && line.journal !== filters.journal) return false;
  if (filters.lettering === "open" && line.match !== null) return false;
  if (filters.lettering === "matched" && line.match === null) return false;
  return matchesQuery(filters.query, group.party?.name ?? "", line.reference, line.label, formatMoney(line.debit), formatMoney(line.credit));
}

export function filterLedger(ledger: Ledger, filters: LedgerFilters): LedgerGroup[] {
  return ledger.groups
    .filter((group) => !filters.withBalanceOnly || group.closing.amount !== 0)
    .map((group) => ({ ...group, lines: group.lines.filter((line) => lineMatches(group, line, filters)) }))
    .filter((group) => group.lines.length > 0 || (!hasActiveFilters(filters) && group.opening.amount !== 0));
}

export interface LedgerPageGroup {
  group: LedgerGroup;
  lines: LedgerLine[];
  complete: boolean;
}

export function pageGroups(groups: readonly LedgerGroup[], page: number, size: number = LEDGER_PAGE_SIZE): LedgerPageGroup[] {
  const first = (page - 1) * size;
  const last = first + size;
  const shown: LedgerPageGroup[] = [];
  let offset = 0;
  for (const group of groups) {
    const start = offset;
    const end = offset + Math.max(group.lines.length, 1);
    offset = end;
    if (end <= first || start >= last) continue;
    const lines = group.lines.slice(Math.max(first - start, 0), Math.max(last - start, 0));
    shown.push({ group, lines, complete: last >= end });
  }
  return shown;
}

export function totalLines(groups: readonly LedgerGroup[]): number {
  return groups.reduce((sum, group) => sum + Math.max(group.lines.length, 1), 0);
}

export function sideLetter(balance: Money, normalSide: "debit" | "credit"): string {
  if (balance.amount === 0) return "";
  const debit = normalSide === "debit" ? balance.amount > 0 : balance.amount < 0;
  return debit ? "D" : "C";
}

export function balanceText(balance: Money, normalSide: "debit" | "credit"): string {
  const letter = sideLetter(balance, normalSide);
  return `${formatMoney({ amount: Math.abs(balance.amount), currency: balance.currency })}${letter === "" ? "" : ` ${letter}`}`;
}

export interface SelectionSummary {
  count: number;
  debit: number;
  credit: number;
  currency: string;
  sameParty: boolean;
  alreadyMatched: boolean;
  canMatch: boolean;
}

export function summarizeSelection(ledger: Ledger, selected: ReadonlySet<string>): SelectionSummary {
  let count = 0;
  let debit = 0;
  let credit = 0;
  let alreadyMatched = false;
  const parties = new Set<string>();
  for (const group of ledger.groups) {
    for (const line of group.lines) {
      if (!selected.has(line.id)) continue;
      count += 1;
      debit += line.debit.amount;
      credit += line.credit.amount;
      alreadyMatched ||= line.match !== null;
      parties.add(group.party?.id ?? "");
    }
  }
  const sameParty = parties.size <= 1;
  return { count, debit, credit, currency: ledger.closing.currency, sameParty, alreadyMatched, canMatch: count >= 2 && sameParty && !alreadyMatched && debit === credit };
}

export function ledgerCsvRows(ledger: Ledger, groups: readonly LedgerGroup[]): string[][] {
  const amount = (money: Money): string => (money.amount === 0 ? "" : (money.amount / 10 ** (money.currency === "XOF" ? 0 : 2)).toFixed(money.currency === "XOF" ? 0 : 2).replace(".", ","));
  return groups.flatMap((group) =>
    group.lines.map((line) => [
      group.party?.name ?? "",
      line.date,
      line.journal,
      line.reference,
      line.label,
      amount(line.debit),
      amount(line.credit),
      balanceText(line.balance, ledger.account.normalSide),
      line.match?.code ?? "",
    ]),
  );
}
