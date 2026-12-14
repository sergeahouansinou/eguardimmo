"use client";

import { rentPaths } from "@eguardimmo/gestion";
import type { ActionableInstallment } from "@eguardimmo/gestion";
import { Badge, EntityCell, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, cx } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { CalendarDays, FileText } from "lucide-react";
import Link from "next/link";
import { RowMenu } from "@/components/ui/RowMenu";
import type { RowMenuItem } from "@/components/ui/RowMenu";
import { nextSort } from "@/features/portefeuille/api/listState";
import { formatDay } from "@/lib/dates";
import { UnitPhoto } from "../parts";
import type { RentOverview, RentRow } from "../schemas";
import { amount } from "../shared";
import type { RentFilters } from "./filters";
import { calledText, documentPill, outstandingText, periodName, placeName, statePill, tenantName, toInstallment, unitName } from "./view";

export const RENT_COLUMNS = [
  { value: "property", label: "Bien et locataire", locked: true },
  { value: "period", label: "Période" },
  { value: "due", label: "Échéance" },
  { value: "lease", label: "Bail" },
  { value: "mandant", label: "Mandant" },
  { value: "total", label: "Appelé" },
  { value: "collected", label: "Encaissé" },
  { value: "outstanding", label: "Reste dû" },
  { value: "document", label: "Document" },
  { value: "state", label: "État" },
];

export const DEFAULT_RENT_COLUMNS = ["property", "period", "total", "collected", "outstanding", "document", "state"];

const TEXT_COLUMNS = ["period", "due", "lease", "mandant"];

export interface LoyersApiTableProps {
  rows: readonly RentRow[];
  totals: RentOverview["meta"]["totals"];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<RentFilters, "sort" | "direction">;
  onSort: (sort: Pick<RentFilters, "sort" | "direction">) => void;
  actionsFor: (installment: ActionableInstallment) => RowMenuItem[];
}

export function LoyersApiTable({ rows, totals, visible, selection, sort, onSort, actionsFor }: LoyersApiTableProps) {
  const shows = (column: string) => column === "property" || visible.includes(column);
  const sortable = (column: RentFilters["sort"]) => ({
    sort: sort.sort === column ? sort.direction : null,
    onSort: () => { onSort(nextSort(sort, column)); },
  });
  const items = (row: RentRow): RowMenuItem[] => [
    { id: "open", label: "Ouvrir l’échéance", icon: CalendarDays, href: rentPaths.installment(row.id) },
    { id: "lease", label: "Ouvrir le bail", icon: FileText, href: `/baux/${encodeURIComponent(row.lease.id)}` },
    ...actionsFor(toInstallment(row)),
  ];

  return (
    <Table density="list" scrollLabel="Liste des loyers, défilement horizontal" aria-label="Loyers du mois">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell {...sortable("tenant")}>Bien et locataire</SortHeaderCell>
          {shows("period") ? <TableHeaderCell>Période</TableHeaderCell> : null}
          {shows("due") ? <SortHeaderCell {...sortable("due_date")}>Échéance</SortHeaderCell> : null}
          {shows("lease") ? <TableHeaderCell>Bail</TableHeaderCell> : null}
          {shows("mandant") ? <TableHeaderCell>Mandant</TableHeaderCell> : null}
          {shows("total") ? <SortHeaderCell numeric {...sortable("total")}>Appelé</SortHeaderCell> : null}
          {shows("collected") ? <TableHeaderCell numeric>Encaissé</TableHeaderCell> : null}
          {shows("outstanding") ? <SortHeaderCell numeric {...sortable("outstanding")}>Reste dû</SortHeaderCell> : null}
          {shows("document") ? <TableHeaderCell>Document</TableHeaderCell> : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const document = documentPill(row);
          const state = statePill(row);
          const name = `${unitName(row)}, ${tenantName(row)}`;
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell label={`Sélectionner le loyer de ${name}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
              <TableCell>
                <EntityCell media={<UnitPhoto />} title={<Link href={rentPaths.installment(row.id)} className="hover:underline">{unitName(row)}</Link>} subtitle={`${tenantName(row)} · ${placeName(row)}`} />
              </TableCell>
              {shows("period") ? <TableCell>{periodName(row)}</TableCell> : null}
              {shows("due") ? <TableCell>{formatDay(row.due_date)}</TableCell> : null}
              {shows("lease") ? <TableCell>{row.lease.reference ?? "—"}</TableCell> : null}
              {shows("mandant") ? <TableCell>{row.mandant?.name ?? "—"}</TableCell> : null}
              {shows("total") ? <TableCell numeric>{calledText(row)}</TableCell> : null}
              {shows("collected") ? <TableCell numeric>{amount(row.amounts.collected)}</TableCell> : null}
              {shows("outstanding") ? <TableCell numeric className={cx(row.amounts.outstanding.amount > 0 && "font-semibold text-fg-danger")}>{outstandingText(row)}</TableCell> : null}
              {shows("document") ? <TableCell>{document === null ? "—" : <Badge tone={document.tone}>{document.label}</Badge>}</TableCell> : null}
              {shows("state") ? <TableCell><Badge tone={state.tone}>{state.label}</Badge></TableCell> : null}
              <TableCell>
                <RowMenu label={`Plus d’actions pour ${name}`} items={items(row)} />
              </TableCell>
            </TableRow>
          );
        })}
        <TableRow total>
          <TableCell />
          <TableCell>Total</TableCell>
          {TEXT_COLUMNS.filter(shows).map((column) => <TableCell key={column} />)}
          {shows("total") ? <TableCell numeric>{amount(totals.called)}</TableCell> : null}
          {shows("collected") ? <TableCell numeric>{amount(totals.collected)}</TableCell> : null}
          {shows("outstanding") ? <TableCell numeric>{amount(totals.outstanding)}</TableCell> : null}
          {shows("document") ? <TableCell /> : null}
          {shows("state") ? <TableCell /> : null}
          <TableCell />
        </TableRow>
      </TableBody>
    </Table>
  );
}
