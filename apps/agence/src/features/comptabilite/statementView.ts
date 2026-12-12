import { csvAmount, csvAmountOrBlank } from "./csv";
import { JOURNAL_LABELS } from "./labels";
import type { LeaseStatement } from "./schemas";

export const STATEMENT_PAGE_SIZE = 25;

export interface StatementTotals {
  called: number;
  paid: number;
  rate: number | null;
}

export function statementTotals(statement: LeaseStatement): StatementTotals {
  const called = statement.lines.reduce((sum, line) => sum + line.debit.amount, 0);
  const paid = statement.lines.reduce((sum, line) => sum + line.credit.amount, 0);
  return { called, paid, rate: called === 0 ? null : Math.round((paid * 100) / called) };
}

export function rateHint(rate: number | null): string {
  return rate === null ? "aucun appel sur la période" : `${String(rate)} % des sommes appelées`;
}

export function statementCsvRows(statement: LeaseStatement): string[][] {
  return statement.lines.map((line) => [
    line.date,
    JOURNAL_LABELS[line.journal],
    line.reference,
    line.label,
    csvAmountOrBlank(line.debit),
    csvAmountOrBlank(line.credit),
    csvAmount(line.balance),
  ]);
}
