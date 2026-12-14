import { csvAmount, csvAmountOrBlank } from "./csv";
import { JOURNAL_LABELS } from "./labels";
import type { JournalLine } from "./api/schemas";

export const EXPORT_PAGE_SIZE = 100;
export const EXPORT_MAX_PAGES = 50;

export async function collectLines(load: (page: number, perPage: number) => Promise<{ lines: JournalLine[]; total: number }>): Promise<{ lines: JournalLine[]; truncated: boolean }> {
  const lines: JournalLine[] = [];
  for (let page = 1; page <= EXPORT_MAX_PAGES; page += 1) {
    const result = await load(page, EXPORT_PAGE_SIZE);
    lines.push(...result.lines);
    if (lines.length >= result.total || result.lines.length === 0) return { lines, truncated: false };
  }
  return { lines, truncated: true };
}

export const LINES_CSV_HEADER = ["Date", "Journal", "Pièce", "Compte", "Tiers", "Libellé", "Débit", "Crédit", "Solde", "Lettrage", "Correction"] as const;

export function linesCsvRows(lines: readonly JournalLine[]): string[][] {
  return lines.map((line) => [
    line.date,
    JOURNAL_LABELS[line.journal],
    line.reference,
    `${line.account.code} ${line.account.label}`,
    line.party?.name ?? "",
    line.label,
    csvAmountOrBlank(line.debit),
    csvAmountOrBlank(line.credit),
    line.balance === null ? "" : csvAmount(line.balance),
    line.match?.code ?? "",
    line.isReversal ? "Contre-passation" : "",
  ]);
}

export const statementLinesCsvRows = (lines: readonly JournalLine[]): string[][] =>
  lines.map((line) => [line.date, JOURNAL_LABELS[line.journal], line.reference, line.label, csvAmountOrBlank(line.debit), csvAmountOrBlank(line.credit), line.balance === null ? "" : csvAmount(line.balance)]);
