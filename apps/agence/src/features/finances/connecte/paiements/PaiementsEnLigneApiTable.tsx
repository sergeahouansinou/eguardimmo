"use client";

import { rentPaths } from "@eguardimmo/gestion";
import { Badge, EntityCell, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { FileText, ReceiptText, Wallet } from "lucide-react";
import { RowMenu } from "@/components/ui/RowMenu";
import type { RowMenuItem } from "@/components/ui/RowMenu";
import { nextSort } from "@/features/portefeuille/api/listState";
import { agenceRoutes } from "@/espace/routes";
import { UnitPhoto } from "../parts";
import type { OnlineRow } from "../schemas";
import { amount } from "../shared";
import { ONLINE_METHOD_LABELS } from "./filters";
import type { OnlineFilters } from "./filters";
import { onlineDay, onlinePill, onlineTenant, onlineUnit } from "./view";

export const ONLINE_COLUMNS = [
  { value: "date", label: "Date" },
  { value: "property", label: "Bien et locataire", locked: true },
  { value: "lease", label: "Bail" },
  { value: "method", label: "Moyen" },
  { value: "amount", label: "Montant" },
  { value: "fees", label: "Frais" },
  { value: "net", label: "Net" },
  { value: "state", label: "État" },
];

export const DEFAULT_ONLINE_COLUMNS = ["date", "property", "method", "amount", "fees", "state"];

export interface PaiementsEnLigneApiTableProps {
  rows: readonly OnlineRow[];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<OnlineFilters, "sort" | "direction">;
  onSort: (sort: Pick<OnlineFilters, "sort" | "direction">) => void;
}

const items = (row: OnlineRow): RowMenuItem[] => [
  { id: "lease", label: "Voir le bail", icon: FileText, href: `/baux/${encodeURIComponent(row.lease.id)}` },
  { id: "payments", label: "Voir les encaissements du bail", icon: Wallet, href: `${rentPaths.payments}?bail=${encodeURIComponent(row.lease.id)}` },
  { id: "detail", label: "Voir la référence du prestataire", icon: ReceiptText, href: `${agenceRoutes.paiementsEnLigne}?bail=${encodeURIComponent(row.lease.id)}` },
];

export function PaiementsEnLigneApiTable({ rows, visible, selection, sort, onSort }: PaiementsEnLigneApiTableProps) {
  const shows = (column: string) => column === "property" || visible.includes(column);
  const sortable = (column: OnlineFilters["sort"]) => ({
    sort: sort.sort === column ? sort.direction : null,
    onSort: () => { onSort(nextSort(sort, column)); },
  });

  return (
    <Table density="list" scrollLabel="Liste des paiements en ligne, défilement horizontal" aria-label="Paiements en ligne">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          {shows("date") ? <SortHeaderCell {...sortable("date")}>Date</SortHeaderCell> : null}
          <SortHeaderCell {...sortable("tenant")}>Bien et locataire</SortHeaderCell>
          {shows("lease") ? <TableHeaderCell>Bail</TableHeaderCell> : null}
          {shows("method") ? <TableHeaderCell>Moyen</TableHeaderCell> : null}
          {shows("amount") ? <SortHeaderCell numeric {...sortable("amount")}>Montant</SortHeaderCell> : null}
          {shows("fees") ? <TableHeaderCell numeric>Frais</TableHeaderCell> : null}
          {shows("net") ? <TableHeaderCell numeric>Net</TableHeaderCell> : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const pill = onlinePill(row);
          const name = `${onlineTenant(row)}, ${onlineDay(row)}`;
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell label={`Sélectionner le paiement de ${name}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
              {shows("date") ? <TableCell>{onlineDay(row)}</TableCell> : null}
              <TableCell>
                <EntityCell media={<UnitPhoto />} title={onlineUnit(row)} subtitle={onlineTenant(row)} />
              </TableCell>
              {shows("lease") ? <TableCell>{row.lease.reference ?? "—"}</TableCell> : null}
              {shows("method") ? <TableCell>{ONLINE_METHOD_LABELS[row.method]}</TableCell> : null}
              {shows("amount") ? <TableCell numeric>{amount(row.amount)}</TableCell> : null}
              {shows("fees") ? <TableCell numeric>{row.fees === null ? "—" : amount(row.fees.total)}</TableCell> : null}
              {shows("net") ? <TableCell numeric>{row.net === null ? "—" : amount(row.net)}</TableCell> : null}
              {shows("state") ? (
                <TableCell>
                  <Badge tone={pill.tone}>{pill.label}</Badge>
                  {row.failure_code === null ? null : <span className="block text-caption text-fg-subtle">{`Échec : ${row.failure_code}`}</span>}
                </TableCell>
              ) : null}
              <TableCell>
                <RowMenu label={`Plus d’actions pour le paiement de ${name}`} items={items(row)} />
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
