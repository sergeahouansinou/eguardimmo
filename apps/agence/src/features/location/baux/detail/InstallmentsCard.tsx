"use client";

import { installmentBadge, collectedOf, periodLabel, useRentInstallments } from "@eguardimmo/gestion";
import type { RentInstallment } from "@eguardimmo/gestion";
import { Alert, Badge, Button, Skeleton, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import { SectionCard } from "@/components/ui/SectionCard";
import { amountText } from "@/features/portefeuille/api/reportingFormat";
import { plural } from "@/features/portefeuille/labels";
import { addMonths, formatDayMonth } from "@/lib/dates";
import type { ReactNode } from "react";
import type { LeaseDetail } from "../../api/schemas";

const PREVIEW = 4;
const PAGE = 100;

function stateOf(row: RentInstallment, settledOn: string | undefined) {
  if (settledOn !== undefined) return { tone: "success" as const, label: `Payé le ${formatDayMonth(settledOn)}` };
  if (row.isOverdue) return { tone: "danger" as const, label: "En retard" };
  return installmentBadge[row.status];
}

export function InstallmentsCard({ lease, todayIso, preview, onSeeAll, scheduleHref }: { lease: LeaseDetail; todayIso: string; preview: boolean; onSeeAll?: () => void; scheduleHref?: ReactNode }) {
  const query = useRentInstallments({ leaseId: lease.id, dueTo: addMonths(todayIso, 1), perPage: PAGE });
  const rows = [...(query.data?.items ?? [])].sort((a, b) => b.dueDate.localeCompare(a.dueDate));
  const shown = preview ? rows.slice(0, PREVIEW) : rows;
  const { total, paid, unpaid, settled_on: settledOn } = lease.installments;

  return (
    <SectionCard
      title={preview ? "Dernières échéances" : "Échéances"}
      action={preview && onSeeAll ? <Button variant="ghost" size="sm" onClick={onSeeAll}>{`Tout voir, ${String(total)}`}</Button> : scheduleHref}
    >
      <div className="flex flex-wrap gap-1.5">
        <Badge tone="neutral">{plural(total, "échéance", "échéances")}</Badge>
        <Badge tone="success">{plural(paid, "payée", "payées")}</Badge>
        <Badge tone={unpaid > 0 ? "danger" : "neutral"}>{plural(unpaid, "impayée", "impayées")}</Badge>
      </div>
      {query.isError ? <Alert tone="danger" title="L’échéancier n’a pas pu être chargé">Rechargez la page. Si le problème persiste, contactez le support.</Alert> : null}
      {query.isPending && !query.isError ? <Skeleton shape="block" className="h-32" /> : null}
      {query.data && shown.length === 0 ? <p className="text-body text-fg-subtle">Aucune échéance appelée pour ce bail.</p> : null}
      {shown.length > 0 ? (
        <Table scrollLabel="Échéances du bail, défilement horizontal" aria-label="Échéances du bail">
          <TableHead>
            <TableRow>
              <TableHeaderCell>Échéance</TableHeaderCell>
              <TableHeaderCell numeric>Appelé</TableHeaderCell>
              <TableHeaderCell numeric>Encaissé</TableHeaderCell>
              <TableHeaderCell numeric>Reste</TableHeaderCell>
              <TableHeaderCell>État</TableHeaderCell>
            </TableRow>
          </TableHead>
          <TableBody>
            {shown.map((row) => {
              const collected = collectedOf(row);
              const state = stateOf(row, settledOn[row.id]);
              return (
                <TableRow key={row.id}>
                  <TableCell>{periodLabel(row.periodStart, row.periodEnd)}</TableCell>
                  <TableCell numeric>{amountText(row.total)}</TableCell>
                  <TableCell numeric>{collected === null ? "—" : amountText(collected)}</TableCell>
                  <TableCell numeric>{row.outstanding === null ? "—" : amountText(row.outstanding)}</TableCell>
                  <TableCell><Badge tone={state.tone}>{state.label}</Badge></TableCell>
                </TableRow>
              );
            })}
          </TableBody>
        </Table>
      ) : null}
    </SectionCard>
  );
}
