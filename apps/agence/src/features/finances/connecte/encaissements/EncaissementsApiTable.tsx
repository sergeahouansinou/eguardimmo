"use client";

import { rentPaths } from "@eguardimmo/gestion";
import { Badge, EntityCell, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { Ban, FileText, Wallet } from "lucide-react";
import Link from "next/link";
import { RowMenu } from "@/components/ui/RowMenu";
import type { RowMenuItem } from "@/components/ui/RowMenu";
import { nextSort } from "@/features/portefeuille/api/listState";
import { formatDay } from "@/lib/dates";
import { UnitPhoto } from "../parts";
import type { CollectionRow, Collections } from "../schemas";
import { amount } from "../shared";
import { METHOD_LABELS } from "./filters";
import type { CollectionFilters } from "./filters";
import { allocationText, feesText, housingName, payerName, statePill } from "./view";

export const COLLECTION_COLUMNS = [
  { value: "tenant", label: "Locataire et logement", locked: true },
  { value: "date", label: "Date" },
  { value: "mandant", label: "Mandant" },
  { value: "method", label: "Mode" },
  { value: "reference", label: "Référence" },
  { value: "allocation", label: "Imputation" },
  { value: "amount", label: "Montant" },
  { value: "fees", label: "Honoraires" },
  { value: "state", label: "État" },
];

export const DEFAULT_COLLECTION_COLUMNS = ["tenant", "date", "mandant", "method", "amount", "fees", "state"];

const TEXT_COLUMNS = ["date", "mandant", "method", "reference", "allocation"];

export interface EncaissementsApiTableProps {
  rows: readonly CollectionRow[];
  totals: Collections["meta"]["totals"];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<CollectionFilters, "sort" | "direction">;
  onSort: (sort: Pick<CollectionFilters, "sort" | "direction">) => void;
  onCancel: ((row: CollectionRow) => void) | null;
}

export function EncaissementsApiTable({ rows, totals, visible, selection, sort, onSort, onCancel }: EncaissementsApiTableProps) {
  const shows = (column: string) => column === "tenant" || visible.includes(column);
  const sortable = (column: CollectionFilters["sort"]) => ({
    sort: sort.sort === column ? sort.direction : null,
    onSort: () => { onSort(nextSort(sort, column)); },
  });
  const items = (row: CollectionRow): RowMenuItem[] => [
    { id: "lease", label: "Ouvrir le bail", icon: FileText, href: `/baux/${encodeURIComponent(row.lease.id)}` },
    { id: "payments", label: "Voir les paiements du bail", icon: Wallet, href: `${rentPaths.payments}?bail=${encodeURIComponent(row.lease.id)}` },
    ...(onCancel !== null && row.state !== "rejected" ? [{ id: "cancel", label: "Annuler le paiement", icon: Ban, tone: "danger" as const, separatorBefore: true, onSelect: () => { onCancel(row); } }] : []),
  ];

  return (
    <Table density="list" scrollLabel="Liste des encaissements, défilement horizontal" aria-label="Encaissements">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell {...sortable("tenant")}>Locataire et logement</SortHeaderCell>
          {shows("date") ? <SortHeaderCell {...sortable("date")}>Date</SortHeaderCell> : null}
          {shows("mandant") ? <SortHeaderCell {...sortable("mandant")}>Mandant</SortHeaderCell> : null}
          {shows("method") ? <TableHeaderCell>Mode</TableHeaderCell> : null}
          {shows("reference") ? <TableHeaderCell>Référence</TableHeaderCell> : null}
          {shows("allocation") ? <TableHeaderCell>Imputation</TableHeaderCell> : null}
          {shows("amount") ? <SortHeaderCell numeric {...sortable("amount")}>Montant</SortHeaderCell> : null}
          {shows("fees") ? <TableHeaderCell numeric>Honoraires</TableHeaderCell> : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const pill = statePill(row);
          const name = `${payerName(row)}, ${formatDay(row.received_on)}`;
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell label={`Sélectionner l’encaissement de ${name}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
              <TableCell>
                <EntityCell media={<UnitPhoto />} title={<Link href={`/baux/${encodeURIComponent(row.lease.id)}`} className="hover:underline">{payerName(row)}</Link>} subtitle={housingName(row)} />
              </TableCell>
              {shows("date") ? <TableCell>{formatDay(row.received_on)}</TableCell> : null}
              {shows("mandant") ? <TableCell>{row.mandant?.name ?? "—"}</TableCell> : null}
              {shows("method") ? <TableCell>{METHOD_LABELS[row.method]}</TableCell> : null}
              {shows("reference") ? <TableCell>{row.reference ?? "—"}</TableCell> : null}
              {shows("allocation") ? <TableCell>{allocationText(row)}</TableCell> : null}
              {shows("amount") ? <TableCell numeric>{amount(row.amount)}</TableCell> : null}
              {shows("fees") ? <TableCell numeric>{feesText(row)}</TableCell> : null}
              {shows("state") ? (
                <TableCell>
                  {pill === null ? "—" : <Badge tone={pill.tone}>{pill.label}</Badge>}
                  {row.cancellation_reason === null ? null : <span className="block max-w-48 truncate text-caption text-fg-subtle">{row.cancellation_reason}</span>}
                </TableCell>
              ) : null}
              <TableCell>
                <RowMenu label={`Plus d’actions pour l’encaissement de ${name}`} items={items(row)} />
              </TableCell>
            </TableRow>
          );
        })}
        <TableRow total>
          <TableCell />
          <TableCell>Total</TableCell>
          {TEXT_COLUMNS.filter(shows).map((column) => <TableCell key={column} />)}
          {shows("amount") ? <TableCell numeric>{amount(totals.amount)}</TableCell> : null}
          {shows("fees") ? <TableCell numeric>{totals.fees === null ? "—" : amount(totals.fees)}</TableCell> : null}
          {shows("state") ? <TableCell /> : null}
          <TableCell />
        </TableRow>
      </TableBody>
    </Table>
  );
}
