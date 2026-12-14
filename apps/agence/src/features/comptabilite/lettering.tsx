"use client";

import { Button, ConfirmDialog, SelectionBar } from "@eguardimmo/ui";
import { useState } from "react";
import type { ReactNode } from "react";
import { useNotify } from "@/features/kit";
import { formatMoney } from "@/features/org/format";
import { useLineMatching } from "./api/hooks";
import type { JournalLine } from "./api/schemas";

export interface LineSelection {
  count: number;
  debit: number;
  credit: number;
  currency: string;
  sameParty: boolean;
  alreadyMatched: boolean;
  canMatch: boolean;
}

export function summarizeLines(lines: readonly JournalLine[]): LineSelection {
  const debit = lines.reduce((sum, line) => sum + line.debit.amount, 0);
  const credit = lines.reduce((sum, line) => sum + line.credit.amount, 0);
  const sameParty = new Set(lines.map((line) => `${line.account.id}:${line.party?.id ?? ""}`)).size <= 1;
  const alreadyMatched = lines.some((line) => line.match !== null);
  return { count: lines.length, debit, credit, currency: lines[0]?.debit.currency ?? "EUR", sameParty, alreadyMatched, canMatch: lines.length >= 2 && sameParty && !alreadyMatched && debit === credit };
}

function hint(summary: LineSelection): string {
  if (!summary.sameParty) return "Choisissez des lignes d’un seul tiers.";
  if (summary.alreadyMatched) return "Une ligne est déjà lettrée : délettrez-la d’abord.";
  if (summary.count < 2) return "Sélectionnez au moins deux lignes.";
  if (summary.debit !== summary.credit) return `Écart de ${formatMoney({ amount: Math.abs(summary.debit - summary.credit), currency: summary.currency })} : les débits doivent égaler les crédits.`;
  return "Les débits égalent les crédits : vous pouvez lettrer.";
}

export function useLettering(lines: readonly JournalLine[], onMatched: () => void) {
  const notify = useNotify();
  const { match, unmatch } = useLineMatching();
  const [target, setTarget] = useState<{ id: string; code: string } | null>(null);
  const summary = summarizeLines(lines);

  const submit = () => {
    match.mutate(lines.map((line) => line.id), {
      onSuccess: (result) => {
        notify.success(`Lignes lettrées sous le code ${result.code}.`);
        onMatched();
      },
      onError: (error) => { notify.error(error.message); },
    });
  };

  const confirm = () => {
    if (target === null) return;
    unmatch.mutate(target.id, {
      onSuccess: () => {
        notify.success(`Lettrage ${target.code} supprimé.`);
        setTarget(null);
      },
      onError: (error) => {
        notify.error(error.message);
        setTarget(null);
      },
    });
  };

  const dialog = (
    <ConfirmDialog
      open={target !== null}
      onOpenChange={(open) => { if (!open) setTarget(null); }}
      title={`Délettrer ${target?.code ?? ""}`}
      description="Les lignes redeviennent non lettrées. Aucune écriture comptable n’est modifiée."
      confirmLabel="Délettrer"
      tone="danger"
      loading={unmatch.isPending}
      onConfirm={confirm}
    />
  );

  return { summary, submit, pending: match.isPending, askUnmatch: setTarget, dialog };
}

export function LetteringBar({ lettering, onClear, children }: { lettering: ReturnType<typeof useLettering>; onClear: () => void; children?: ReactNode }) {
  const { summary } = lettering;
  return (
    <SelectionBar
      count={summary.count}
      onClear={onClear}
      summary={`Débit ${formatMoney({ amount: summary.debit, currency: summary.currency })} · Crédit ${formatMoney({ amount: summary.credit, currency: summary.currency })}`}
    >
      <span role="status" aria-label="État du lettrage" className="font-normal">
        {hint(summary)}
      </span>
      <Button variant="accent" size="sm" disabled={!summary.canMatch} loading={lettering.pending} onClick={lettering.submit}>
        Lettrer
      </Button>
      {children}
    </SelectionBar>
  );
}
