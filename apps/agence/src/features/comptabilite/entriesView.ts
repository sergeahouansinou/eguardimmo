import { formatDate } from "@/features/shared/dates";
import { matchesQuery } from "@/lib/text";
import { JOURNAL_LABELS, sourceLabel } from "./labels";
import type { EntrySummary } from "./schemas";

export function filterEntries(entries: readonly EntrySummary[], query: string): EntrySummary[] {
  return entries.filter((entry) => matchesQuery(query, entry.reference, entry.label, JOURNAL_LABELS[entry.journal], sourceLabel(entry.sourceType), formatDate(entry.date)));
}

export function entriesCsvRows(entries: readonly EntrySummary[]): string[][] {
  return entries.map((entry) => [
    entry.date,
    JOURNAL_LABELS[entry.journal],
    entry.reference,
    entry.label,
    sourceLabel(entry.sourceType),
    entry.linesCount === null ? "" : String(entry.linesCount),
    entry.reversalOfId === null ? "" : "Contre-passation",
  ]);
}
