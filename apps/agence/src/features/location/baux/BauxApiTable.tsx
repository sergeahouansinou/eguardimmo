"use client";

import { bauxPaths } from "@eguardimmo/gestion";
import { Badge, Icon, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { Building2 } from "lucide-react";
import Link from "next/link";
import { RowMenu } from "@/components/ui/RowMenu";
import { nextSort } from "@/features/portefeuille/api/listState";
import { amountText, dayText } from "@/features/portefeuille/api/reportingFormat";
import { LEASE_STATE_TEXT, lettingText, names, unitLineText } from "../api/format";
import type { LeaseRow } from "../api/schemas";
import type { LeaseFilters, LeaseSort } from "./bauxFilters";
import type { useLeaseActions } from "./LeaseActions";

export const LEASE_COLUMNS = [
  { value: "lease", label: "Bail", locked: true },
  { value: "tenant", label: "Locataire" },
  { value: "letting", label: "Location" },
  { value: "mandant", label: "Mandant" },
  { value: "rent", label: "Loyer CC" },
  { value: "net", label: "Loyer hors charges" },
  { value: "charges", label: "Charges" },
  { value: "deposit", label: "Dépôt" },
  { value: "start", label: "Début" },
  { value: "end", label: "Fin du bail" },
  { value: "debt", label: "Dette" },
  { value: "state", label: "État" },
];

export const DEFAULT_LEASE_COLUMNS = ["lease", "tenant", "letting", "mandant", "rent", "end", "debt", "state"];

export interface BauxApiTableProps {
  rows: readonly LeaseRow[];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<LeaseFilters, "sort" | "direction">;
  onSort: (sort: Pick<LeaseFilters, "sort" | "direction">) => void;
  itemsFor: ReturnType<typeof useLeaseActions>["itemsFor"];
}

export function BauxApiTable({ rows, visible, selection, sort, onSort, itemsFor }: BauxApiTableProps) {
  const shows = (column: string) => column === "lease" || visible.includes(column);
  const sortable = (column: LeaseSort) => ({
    sort: sort.sort === column ? sort.direction : null,
    onSort: () => { onSort(nextSort(sort, column)); },
  });

  return (
    <Table density="list" scrollLabel="Liste des baux, défilement horizontal" aria-label="Baux">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell {...sortable("reference")}>Bail</SortHeaderCell>
          {shows("tenant") ? <SortHeaderCell {...sortable("tenant")}>Locataire</SortHeaderCell> : null}
          {shows("letting") ? <TableHeaderCell>Location</TableHeaderCell> : null}
          {shows("mandant") ? <TableHeaderCell>Mandant</TableHeaderCell> : null}
          {shows("rent") ? <SortHeaderCell numeric {...sortable("rent")}>Loyer CC</SortHeaderCell> : null}
          {shows("net") ? <TableHeaderCell numeric>Loyer hors charges</TableHeaderCell> : null}
          {shows("charges") ? <TableHeaderCell numeric>Charges</TableHeaderCell> : null}
          {shows("deposit") ? <TableHeaderCell numeric>Dépôt</TableHeaderCell> : null}
          {shows("start") ? <SortHeaderCell {...sortable("start")}>Début</SortHeaderCell> : null}
          {shows("end") ? <SortHeaderCell {...sortable("end")}>Fin du bail</SortHeaderCell> : null}
          {shows("debt") ? <SortHeaderCell numeric {...sortable("debt")}>Dette</SortHeaderCell> : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const pill = LEASE_STATE_TEXT[row.state];
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell label={`Sélectionner le bail ${row.reference}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
              <TableCell strong>
                <span className="flex items-center gap-3">
                  <span aria-hidden="true" className="flex size-10 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle">
                    <Icon icon={Building2} />
                  </span>
                  <span className="min-w-0">
                    <Link href={bauxPaths.detail(row.id)} className="whitespace-nowrap hover:underline">{row.reference}</Link>
                    <span className="block text-caption font-normal text-fg-subtle">{unitLineText(row.unit)}</span>
                  </span>
                </span>
              </TableCell>
              {shows("tenant") ? <TableCell>{names(row.tenants)}</TableCell> : null}
              {shows("letting") ? <TableCell>{lettingText(row)}</TableCell> : null}
              {shows("mandant") ? <TableCell>{row.mandant?.display_name ?? "—"}</TableCell> : null}
              {shows("rent") ? <TableCell numeric>{row.rent === null ? "—" : amountText(row.rent.total)}</TableCell> : null}
              {shows("net") ? <TableCell numeric>{row.rent === null ? "—" : amountText(row.rent.rent)}</TableCell> : null}
              {shows("charges") ? <TableCell numeric>{row.rent === null ? "—" : amountText(row.rent.charges)}</TableCell> : null}
              {shows("deposit") ? <TableCell numeric>{row.rent?.deposit ? amountText(row.rent.deposit) : "—"}</TableCell> : null}
              {shows("start") ? <TableCell>{dayText(row.start_date)}</TableCell> : null}
              {shows("end") ? <TableCell>{dayText(row.end_date)}</TableCell> : null}
              {shows("debt") ? <TableCell numeric>{row.debt === null ? <span className="text-fg-subtle">—</span> : <span className="text-fg-danger">{amountText(row.debt.amount)}</span>}</TableCell> : null}
              {shows("state") ? <TableCell><Badge tone={pill.tone}>{pill.label}</Badge></TableCell> : null}
              <TableCell>
                <RowMenu label={`Plus d’actions pour le bail ${row.reference}`} items={itemsFor(row)} />
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
