import { Badge, IconButton } from "@eguardimmo/ui";
import { Unlink } from "lucide-react";
import Link from "next/link";
import { DataTable } from "@/features/kit";
import type { Column } from "@/features/kit";
import { formatMoney } from "@/features/org/format";
import type { Money } from "@/features/org/schemas";
import { formatDate } from "@/features/shared/dates";
import { JOURNAL_LABELS } from "./labels";
import type { LedgerGroup, LedgerLine } from "./ledgerSchemas";
import { balanceText } from "./ledgerView";
import { entryHref } from "./paths";

const amountOrBlank = (money: Money): string => (money.amount === 0 ? "" : formatMoney(money));

interface Props {
  group: LedgerGroup;
  lines: readonly LedgerLine[];
  complete: boolean;
  normalSide: "debit" | "credit";
  selection?: {
    selected: ReadonlySet<string>;
    onToggle: (id: string) => void;
    onToggleAll: (ids: readonly string[], selectAll: boolean) => void;
  };
  onUnmatch?: (match: { id: string; code: string }) => void;
}

export function LedgerGroupTable({ group, lines, complete, normalSide, selection, onUnmatch }: Props) {
  const name = group.party?.name ?? "Écritures sans tiers";
  const columns: readonly Column<LedgerLine>[] = [
    { id: "date", header: "Date", cell: (line) => formatDate(line.date) },
    { id: "journal", header: "Journal", cell: (line) => JOURNAL_LABELS[line.journal] },
    {
      id: "reference",
      header: "Pièce",
      role: "title",
      cell: (line) => (
        <Link href={entryHref(line.entryId)} className="inline-flex min-h-11 items-center text-action-on-subtle underline underline-offset-2">
          {line.reference}
          <span className="sr-only">, {line.label}</span>
        </Link>
      ),
    },
    { id: "label", header: "Libellé", cell: (line) => line.label },
    { id: "debit", header: "Débit", numeric: true, cell: (line) => amountOrBlank(line.debit) },
    { id: "credit", header: "Crédit", numeric: true, cell: (line) => amountOrBlank(line.credit) },
    { id: "balance", header: "Solde", numeric: true, cell: (line) => balanceText(line.balance, normalSide) },
    {
      id: "match",
      header: "Lettrage",
      role: "status",
      cell: (line) =>
        line.match === null ? null : (
          <span className="inline-flex items-center gap-1">
            <Badge>{line.match.code}</Badge>
            {onUnmatch === undefined ? null : (
              <IconButton
                icon={Unlink}
                label={`Délettrer le lettrage ${line.match.code}`}
                size="sm"
                onClick={() => {
                  if (line.match !== null) onUnmatch(line.match);
                }}
              />
            )}
          </span>
        ),
    },
  ];

  return (
    <section aria-label={name} className="flex flex-col gap-2">
      <header className="flex flex-wrap items-baseline justify-between gap-2">
        <h2 className="text-body font-medium text-fg">{name}</h2>
        {group.opening.amount === 0 ? null : <span className="text-caption text-fg-subtle">Ouverture : {balanceText(group.opening, normalSide)}</span>}
      </header>
      <DataTable
        caption={`Grand livre, ${name}`}
        columns={columns}
        rows={lines}
        getRowId={(line) => line.id}
        {...(selection === undefined
          ? {}
          : {
              selection: {
                selected: selection.selected,
                onToggle: selection.onToggle,
                onToggleAll: (selectAll: boolean) => {
                  selection.onToggleAll(
                    lines.map((line) => line.id),
                    selectAll,
                  );
                },
                rowLabel: (line: LedgerLine) => `Sélectionner ${line.reference}, ${line.label}`,
              },
            })}
        footerLabel={`Total ${name}`}
        {...(complete ? { footer: { debit: formatMoney(group.debit), credit: formatMoney(group.credit), balance: balanceText(group.closing, normalSide) } } : {})}
      />
    </section>
  );
}
