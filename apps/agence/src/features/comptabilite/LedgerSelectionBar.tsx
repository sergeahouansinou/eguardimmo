import { Button } from "@eguardimmo/ui";
import { formatMoney } from "@/features/org/format";
import type { SelectionSummary } from "./ledgerView";

interface Props {
  summary: SelectionSummary;
  loading: boolean;
  onMatch: () => void;
  onClear: () => void;
}

function hint(summary: SelectionSummary): string {
  if (!summary.sameParty) return "Choisissez des lignes d’un seul tiers.";
  if (summary.alreadyMatched) return "Une ligne est déjà lettrée : délettrez-la d’abord.";
  if (summary.count < 2) return "Sélectionnez au moins deux lignes.";
  if (summary.debit !== summary.credit) return `Écart de ${formatMoney({ amount: Math.abs(summary.debit - summary.credit), currency: summary.currency })} : les débits doivent égaler les crédits.`;
  return "Les débits égalent les crédits : vous pouvez lettrer.";
}

export function LedgerSelectionBar({ summary, loading, onMatch, onClear }: Props) {
  return (
    <div role="region" aria-label="Sélection à lettrer" className="sticky bottom-2 z-10 flex flex-wrap items-center justify-between gap-2 rounded-md border border-line bg-surface p-3 shadow-md">
      <div className="flex flex-col">
        <span className="text-body font-medium text-fg">
          {summary.count} ligne{summary.count > 1 ? "s" : ""} · débit {formatMoney({ amount: summary.debit, currency: summary.currency })} · crédit {formatMoney({ amount: summary.credit, currency: summary.currency })}
        </span>
        <span role="status" className="text-caption text-fg-subtle">
          {hint(summary)}
        </span>
      </div>
      <div className="flex gap-2">
        <Button variant="ghost" onClick={onClear}>
          Tout désélectionner
        </Button>
        <Button variant="primary" disabled={!summary.canMatch} loading={loading} onClick={onMatch}>
          Lettrer
        </Button>
      </div>
    </div>
  );
}
