"use client";

import { bauxPaths, tenantRequestsPaths } from "@eguardimmo/gestion";
import { Avatar, Badge, Icon, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { Building2, CalendarPlus, ClipboardCheck, FileText } from "lucide-react";
import Link from "next/link";
import { RowMenu } from "@/components/ui/RowMenu";
import { initialsOf } from "@/lib/text";
import { nextSort } from "@/features/portefeuille/api/listState";
import { dayText } from "@/features/portefeuille/api/reportingFormat";
import { names, streetText } from "../api/format";
import type { InspectionRow } from "../api/schemas";
import type { InspectionFilters } from "./edlFilters";
import { KIND_TEXT, SIGNATURE_TEXT, performerText, publicationText } from "./edlView";

export const INSPECTION_COLUMNS = [
  { value: "unit", label: "Bien", locked: true },
  { value: "kind", label: "Type" },
  { value: "date", label: "Date" },
  { value: "tenant", label: "Locataire" },
  { value: "lease", label: "Bail" },
  { value: "performer", label: "Réalisé par" },
  { value: "signatories", label: "Signataires" },
  { value: "state", label: "État" },
];

export const DEFAULT_INSPECTION_COLUMNS = ["unit", "kind", "date", "tenant", "performer", "state"];

export interface EdlApiTableProps {
  rows: readonly InspectionRow[];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<InspectionFilters, "sort" | "direction">;
  onSort: (sort: Pick<InspectionFilters, "sort" | "direction">) => void;
}

export function EdlApiTable({ rows, visible, selection, sort, onSort }: EdlApiTableProps) {
  const shows = (column: string) => column === "unit" || visible.includes(column);
  const sortable = (column: InspectionFilters["sort"]) => ({
    sort: sort.sort === column ? sort.direction : null,
    onSort: () => { onSort(nextSort(sort, column)); },
  });

  return (
    <Table density="list" scrollLabel="Liste des états des lieux, défilement horizontal" aria-label="États des lieux">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell {...sortable("unit")}>Bien</SortHeaderCell>
          {shows("kind") ? <TableHeaderCell>Type</TableHeaderCell> : null}
          {shows("date") ? <SortHeaderCell {...sortable("date")}>Date</SortHeaderCell> : null}
          {shows("tenant") ? <TableHeaderCell>Locataire</TableHeaderCell> : null}
          {shows("lease") ? <TableHeaderCell>Bail</TableHeaderCell> : null}
          {shows("performer") ? <TableHeaderCell>Réalisé par</TableHeaderCell> : null}
          {shows("signatories") ? <TableHeaderCell numeric>Signataires</TableHeaderCell> : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const signature = SIGNATURE_TEXT[row.state];
          const label = `${KIND_TEXT[row.kind].toLowerCase()} du ${dayText(row.performed_on)}, ${row.unit?.reference ?? row.lease.reference}`;
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell label={`Sélectionner l’état des lieux ${label}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
              <TableCell strong>
                <span className="flex items-center gap-3">
                  <span aria-hidden="true" className="flex size-10 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle"><Icon icon={Building2} /></span>
                  <span className="min-w-0">
                    <Link href={tenantRequestsPaths.inspection(row.id)} className="hover:underline">{row.unit?.reference ?? row.lease.reference}</Link>
                    {row.unit === null ? null : <span className="block text-caption font-normal text-fg-subtle">{streetText(row.unit)}</span>}
                  </span>
                </span>
              </TableCell>
              {shows("kind") ? <TableCell>{KIND_TEXT[row.kind]}</TableCell> : null}
              {shows("date") ? <TableCell>{dayText(row.performed_on)}</TableCell> : null}
              {shows("tenant") ? <TableCell>{names(row.tenants)}</TableCell> : null}
              {shows("lease") ? <TableCell><Link href={bauxPaths.detail(row.lease.id)} className="whitespace-nowrap hover:underline">{row.lease.reference}</Link></TableCell> : null}
              {shows("performer") ? (
                <TableCell>
                  <span className="flex items-center gap-2">
                    {row.recorded_by === null ? null : <Avatar initials={initialsOf(row.recorded_by.name)} size="sm" />}
                    <span>{performerText(row)}</span>
                  </span>
                </TableCell>
              ) : null}
              {shows("signatories") ? <TableCell numeric>{row.signatories}</TableCell> : null}
              {shows("state") ? (
                <TableCell>
                  <span className="flex flex-wrap gap-1">
                    <Badge tone={signature.tone}>{signature.label}</Badge>
                    <Badge tone={row.published_on === null ? "neutral" : "info"}>{publicationText(row)}</Badge>
                  </span>
                </TableCell>
              ) : null}
              <TableCell>
                <RowMenu
                  label={`Plus d’actions pour l’état des lieux ${label}`}
                  items={[
                    { id: "open", label: "Ouvrir", icon: ClipboardCheck, href: tenantRequestsPaths.inspection(row.id) },
                    { id: "lease", label: "Ouvrir le bail", icon: FileText, href: bauxPaths.detail(row.lease.id) },
                    { id: "new", label: "Nouvel état des lieux pour ce bail", icon: CalendarPlus, href: tenantRequestsPaths.inspectionNew(row.lease.id) },
                  ]}
                />
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
