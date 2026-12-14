"use client";

import { Badge, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import Link from "next/link";
import type { ReactNode } from "react";
import { PillBadge } from "@/components/ui/PillBadge";
import { mandantHref, mandatHref } from "@/espace/routes";
import { nextSort } from "../api/listState";
import { dayText, unitCountText } from "../api/reportingFormat";
import { END_REQUEST_PILL } from "../labels";
import type { Pill } from "../labels";
import type { MandateFilters } from "./mandatsFilters";

export interface MandateLine {
  id: string;
  reference: string;
  mandant: { id: string; name: string; legal: string } | null;
  units: number;
  fee: string;
  payoutDay: number | null;
  endDate: string | null;
  pill: Pill;
  endRequest: boolean;
}

export const MANDATE_COLUMNS = [
  { value: "reference", label: "Numéro", locked: true },
  { value: "mandant", label: "Mandant" },
  { value: "units", label: "Biens" },
  { value: "fee", label: "Honoraires" },
  { value: "payout", label: "Reversement" },
  { value: "end", label: "Échéance" },
  { value: "state", label: "État" },
];

type SortChoice = Pick<MandateFilters, "sort" | "direction">;

export interface MandatsApiTableProps {
  rows: readonly MandateLine[];
  visible: readonly string[];
  selection: Selection;
  sort?: SortChoice;
  onSort: (sort: SortChoice) => void;
  renderMenu: (row: MandateLine) => ReactNode;
}

export function MandatsApiTable({ rows, visible, selection, sort, onSort, renderMenu }: MandatsApiTableProps) {
  const shows = (column: string) => column === "reference" || visible.includes(column);
  const header = (column: SortChoice["sort"], label: string) =>
    sort === undefined ? (
      <TableHeaderCell>{label}</TableHeaderCell>
    ) : (
      <SortHeaderCell sort={sort.sort === column ? sort.direction : null} onSort={() => { onSort(nextSort(sort, column)); }}>
        {label}
      </SortHeaderCell>
    );

  return (
    <Table density="list" scrollLabel="Liste des mandats, défilement horizontal" aria-label="Liste des mandats">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          {header("reference", "Numéro")}
          {shows("mandant") ? header("mandant", "Mandant") : null}
          {shows("units") ? header("units", "Biens") : null}
          {shows("fee") ? <TableHeaderCell>Honoraires</TableHeaderCell> : null}
          {shows("payout") ? <TableHeaderCell>Reversement</TableHeaderCell> : null}
          {shows("end") ? header("end_date", "Échéance") : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => (
          <TableRow key={row.id} selected={selection.isSelected(row.id)}>
            <SelectCell label={`Sélectionner le mandat ${row.reference}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
            <TableCell strong>
              <Link href={mandatHref(row.id)} className="whitespace-nowrap hover:underline">{row.reference}</Link>
            </TableCell>
            {shows("mandant") ? (
              <TableCell>
                {row.mandant ? (
                  <>
                    <Link href={mandantHref(row.mandant.id)} className="font-medium text-fg hover:underline">{row.mandant.name}</Link>
                    <span className="block text-caption text-fg-subtle">{row.mandant.legal}</span>
                  </>
                ) : (
                  "—"
                )}
              </TableCell>
            ) : null}
            {shows("units") ? <TableCell>{unitCountText(row.units)}</TableCell> : null}
            {shows("fee") ? <TableCell>{row.fee}</TableCell> : null}
            {shows("payout") ? <TableCell>{row.payoutDay === null ? "—" : `Le ${String(row.payoutDay)}`}</TableCell> : null}
            {shows("end") ? <TableCell>{dayText(row.endDate)}</TableCell> : null}
            {shows("state") ? (
              <TableCell>
                <span className="flex flex-wrap items-center gap-1">
                  <Badge tone={row.pill.tone}>{row.pill.label}</Badge>
                  {row.endRequest ? <PillBadge pill={END_REQUEST_PILL} /> : null}
                </span>
              </TableCell>
            ) : null}
            <TableCell>{renderMenu(row)}</TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
