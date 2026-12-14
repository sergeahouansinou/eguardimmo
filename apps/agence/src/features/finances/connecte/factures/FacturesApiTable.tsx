"use client";

import { invoicingPaths } from "@eguardimmo/gestion";
import type { ActionableInvoice } from "@eguardimmo/gestion";
import { Avatar, Badge, EntityCell, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { FileText } from "lucide-react";
import Link from "next/link";
import { RowMenu } from "@/components/ui/RowMenu";
import type { RowMenuItem } from "@/components/ui/RowMenu";
import { nextSort } from "@/features/portefeuille/api/listState";
import { initialsOf } from "@/lib/text";
import type { InvoiceOverview, InvoiceRow } from "../schemas";
import { amount } from "../shared";
import type { InvoiceFilters } from "./filters";
import { dayOrDash, invoiceName, invoicePill, recipientName, toInvoice } from "./view";

export const INVOICE_COLUMNS = [
  { value: "number", label: "Numéro", locked: true },
  { value: "party", label: "Mandant" },
  { value: "subject", label: "Objet" },
  { value: "issued", label: "Date" },
  { value: "due", label: "Échéance" },
  { value: "net", label: "HT" },
  { value: "gross", label: "TTC" },
  { value: "outstanding", label: "Reste dû" },
  { value: "state", label: "État" },
];

export const DEFAULT_INVOICE_COLUMNS = ["number", "party", "subject", "issued", "due", "net", "gross", "state"];

const TEXT_COLUMNS = ["party", "subject", "issued", "due"];

export interface FacturesApiTableProps {
  rows: readonly InvoiceRow[];
  totals: InvoiceOverview["meta"]["totals"];
  visible: readonly string[];
  selection: Selection;
  sort: Pick<InvoiceFilters, "sort" | "direction">;
  onSort: (sort: Pick<InvoiceFilters, "sort" | "direction">) => void;
  actionsFor: (invoice: ActionableInvoice) => RowMenuItem[];
}

export function FacturesApiTable({ rows, totals, visible, selection, sort, onSort, actionsFor }: FacturesApiTableProps) {
  const shows = (column: string) => column === "number" || visible.includes(column);
  const sortable = (column: InvoiceFilters["sort"]) => ({
    sort: sort.sort === column ? sort.direction : null,
    onSort: () => { onSort(nextSort(sort, column)); },
  });
  const items = (row: InvoiceRow): RowMenuItem[] => [{ id: "open", label: "Ouvrir la facture", icon: FileText, href: invoicingPaths.invoice(row.id) }, ...actionsFor(toInvoice(row))];

  return (
    <Table density="list" scrollLabel="Liste des factures, défilement horizontal" aria-label="Factures">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell {...sortable("number")}>Numéro</SortHeaderCell>
          {shows("party") ? <SortHeaderCell {...sortable("party")}>Mandant</SortHeaderCell> : null}
          {shows("subject") ? <TableHeaderCell>Objet</TableHeaderCell> : null}
          {shows("issued") ? <SortHeaderCell {...sortable("issued_on")}>Date</SortHeaderCell> : null}
          {shows("due") ? <SortHeaderCell {...sortable("due_on")}>Échéance</SortHeaderCell> : null}
          {shows("net") ? <TableHeaderCell numeric>HT</TableHeaderCell> : null}
          {shows("gross") ? <SortHeaderCell numeric {...sortable("total")}>TTC</SortHeaderCell> : null}
          {shows("outstanding") ? <TableHeaderCell numeric>Reste dû</TableHeaderCell> : null}
          {shows("state") ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const pill = invoicePill(row);
          const name = `${invoiceName(row)}, ${recipientName(row)}`;
          return (
            <TableRow key={row.id} selected={selection.isSelected(row.id)}>
              <SelectCell label={`Sélectionner la facture ${name}`} checked={selection.isSelected(row.id)} onToggle={() => { selection.toggle(row.id); }} />
              <TableCell strong>
                <Link href={invoicingPaths.invoice(row.id)} className="hover:underline">{invoiceName(row)}</Link>
              </TableCell>
              {shows("party") ? (
                <TableCell>
                  <EntityCell media={<Avatar initials={initialsOf(recipientName(row))} size="md" />} title={recipientName(row)} subtitle={row.recipient.is_mandant ? "Mandant" : "Destinataire"} />
                </TableCell>
              ) : null}
              {shows("subject") ? <TableCell><span className="block max-w-60 truncate">{row.subject ?? "—"}</span></TableCell> : null}
              {shows("issued") ? <TableCell>{dayOrDash(row.issued_on)}</TableCell> : null}
              {shows("due") ? <TableCell>{dayOrDash(row.due_on)}</TableCell> : null}
              {shows("net") ? <TableCell numeric>{amount(row.total_net)}</TableCell> : null}
              {shows("gross") ? <TableCell numeric>{amount(row.total_gross)}</TableCell> : null}
              {shows("outstanding") ? <TableCell numeric>{row.outstanding === null ? "—" : amount(row.outstanding)}</TableCell> : null}
              {shows("state") ? <TableCell><Badge tone={pill.tone}>{pill.label}</Badge></TableCell> : null}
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
          {shows("net") ? <TableCell numeric>{amount(totals.total_net)}</TableCell> : null}
          {shows("gross") ? <TableCell numeric>{amount(totals.total_gross)}</TableCell> : null}
          {shows("outstanding") ? <TableCell /> : null}
          {shows("state") ? <TableCell /> : null}
          <TableCell />
        </TableRow>
      </TableBody>
    </Table>
  );
}
