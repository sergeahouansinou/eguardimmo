"use client";

import { Avatar, Badge, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { Eye, FilePlus, FileText } from "lucide-react";
import Link from "next/link";
import { RowMenu } from "@/components/ui/RowMenu";
import { agenceRoutes, mandantHref, mandatHref } from "@/espace/routes";
import { initialsOf } from "@/lib/text";
import { nextSort } from "../api/listState";
import { MANDANT_STATE_TEXT, amountText, dayText, mandantLegalText, unitCountText } from "../api/reportingFormat";
import type { MandantListRow } from "../api/reportingSchemas";
import type { MandantFilters } from "./mandantsFilters";

export const MANDANT_COLUMNS = [
  { value: "mandant", label: "Mandant", locked: true },
  { value: "mandat", label: "Mandat" },
  { value: "units", label: "Biens" },
  { value: "rent", label: "Loyers appelés" },
  { value: "payable", label: "À reverser" },
  { value: "end", label: "Fin du mandat" },
  { value: "state", label: "État" },
];

type SortKey = MandantFilters["sort"];

export interface MandantsApiTableProps {
  rows: readonly MandantListRow[];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<MandantFilters, "sort" | "direction">;
  onSort: (sort: Pick<MandantFilters, "sort" | "direction">) => void;
  canWrite: boolean;
}

export function MandantsApiTable({ rows, visible, selection, sort, onSort, canWrite }: MandantsApiTableProps) {
  const shows = (column: string) => column === "mandant" || visible.includes(column);
  const sortable = (column: SortKey) => ({
    sort: sort.sort === column ? sort.direction : null,
    onSort: () => { onSort(nextSort(sort, column)); },
  });

  return (
    <Table density="list" scrollLabel="Liste des mandants, défilement horizontal" aria-label="Liste des mandants">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell {...sortable("name")}>Mandant</SortHeaderCell>
          {shows("mandat") ? <TableHeaderCell>Mandat</TableHeaderCell> : null}
          {shows("units") ? <TableHeaderCell>Biens</TableHeaderCell> : null}
          {shows("rent") ? <SortHeaderCell numeric {...sortable("monthly_rent")}>Loyers appelés</SortHeaderCell> : null}
          {shows("payable") ? <SortHeaderCell numeric {...sortable("payable")}>À reverser</SortHeaderCell> : null}
          {shows("end") ? <SortHeaderCell {...sortable("end_date")}>Fin du mandat</SortHeaderCell> : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const { mandant } = row;
          const pill = MANDANT_STATE_TEXT[row.state];
          return (
            <TableRow key={mandant.id} selected={selection.isSelected(mandant.id)}>
              <SelectCell label={`Sélectionner ${mandant.display_name}`} checked={selection.isSelected(mandant.id)} onToggle={() => { selection.toggle(mandant.id); }} />
              <TableCell strong>
                <span className="flex items-center gap-3">
                  <Avatar initials={initialsOf(mandant.display_name)} size="md" />
                  <span className="min-w-0">
                    <Link href={mandantHref(mandant.id)} className="hover:underline">{mandant.display_name}</Link>
                    <span className="block text-caption font-normal text-fg-subtle">{mandantLegalText(mandant)}</span>
                  </span>
                </span>
              </TableCell>
              {shows("mandat") ? <TableCell><Link href={mandatHref(row.mandate.id)} className="whitespace-nowrap hover:underline">{row.mandate.reference}</Link></TableCell> : null}
              {shows("units") ? <TableCell>{unitCountText(row.unit_count)}</TableCell> : null}
              {shows("rent") ? <TableCell numeric>{amountText(row.monthly_rent)}</TableCell> : null}
              {shows("payable") ? <TableCell numeric>{row.payable === null ? "—" : amountText(row.payable)}</TableCell> : null}
              {shows("end") ? <TableCell>{dayText(row.mandate.end_date)}</TableCell> : null}
              {shows("state") ? <TableCell><Badge tone={pill.tone}>{pill.label}</Badge></TableCell> : null}
              <TableCell>
                <RowMenu
                  label={`Plus d'actions pour ${mandant.display_name}`}
                  items={[
                    { id: "fiche", label: "Voir la fiche", icon: Eye, href: mandantHref(mandant.id) },
                    { id: "mandat", label: "Voir le mandat", icon: FileText, href: mandatHref(row.mandate.id) },
                    ...(canWrite ? [{ id: "nouveau", label: "Nouveau mandat", icon: FilePlus, href: `${agenceRoutes.mandatNew}?mandant=${mandant.id}` }] : []),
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
