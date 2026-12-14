"use client";

import { Badge, IconButton, SelectAllCell, SelectCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import type { Selection } from "@eguardimmo/ui";
import { Unlink } from "lucide-react";
import Link from "next/link";
import { Fragment } from "react";
import type { ReactNode } from "react";
import { formatMoney } from "@/features/org/format";
import type { Money } from "@/features/org/schemas";
import { formatDate } from "@/features/shared/dates";
import type { JournalLine } from "./api/schemas";
import { JOURNAL_LABELS } from "./labels";
import { entryHref } from "./paths";

export type LineColumn = "date" | "journal" | "reference" | "account" | "label" | "debit" | "credit" | "balance" | "match";

export const LINE_COLUMNS: readonly { value: LineColumn; label: string }[] = [
  { value: "date", label: "Date" },
  { value: "journal", label: "Journal" },
  { value: "reference", label: "Pièce" },
  { value: "account", label: "Compte" },
  { value: "label", label: "Libellé" },
  { value: "debit", label: "Débit" },
  { value: "credit", label: "Crédit" },
  { value: "balance", label: "Solde" },
  { value: "match", label: "Lettrage" },
];

const NUMERIC: readonly LineColumn[] = ["debit", "credit", "balance"];

export const amountOrBlank = (money: Money): string => (money.amount === 0 ? "" : formatMoney(money));

export interface TotalRow {
  label: ReactNode;
  debit: Money;
  credit: Money;
  balance?: string | undefined;
}

export interface LineSection {
  key: string;
  title?: ReactNode;
  lines: readonly JournalLine[];
  total?: TotalRow | undefined;
}

interface Props {
  label: string;
  columns: readonly LineColumn[];
  sections: readonly LineSection[];
  formatBalance?: (money: Money) => string;
  total?: TotalRow | undefined;
  selection?: Selection;
  onUnmatch?: (match: { id: string; code: string }) => void;
  actions?: (line: JournalLine) => ReactNode;
}

export function JournalTable({ label, columns, sections, formatBalance = (money) => formatMoney(money), total, selection, onUnmatch, actions }: Props) {
  const shown = LINE_COLUMNS.filter((column) => columns.includes(column.value));
  const width = shown.length + (selection === undefined ? 0 : 1) + (actions === undefined ? 0 : 1);

  const cell = (column: LineColumn, line: JournalLine): ReactNode => {
    switch (column) {
      case "date":
        return formatDate(line.date);
      case "journal":
        return JOURNAL_LABELS[line.journal];
      case "reference":
        return (
          <Link href={entryHref(line.entryId)} className="inline-flex items-center text-action-on-subtle underline underline-offset-2">
            {line.reference}
            <span className="sr-only">, {line.label}</span>
          </Link>
        );
      case "account":
        return (
          <span>
            {line.account.code} · {line.account.label}
            {line.party?.name ? <span className="block text-caption text-fg-subtle">{line.party.name}</span> : null}
          </span>
        );
      case "label":
        return line.label;
      case "debit":
        return amountOrBlank(line.debit);
      case "credit":
        return amountOrBlank(line.credit);
      case "balance":
        return line.balance === null ? "" : formatBalance(line.balance);
      case "match": {
        const match = line.match;
        if (match === null) return null;
        return (
          <span className="inline-flex items-center gap-1">
            <Badge>{match.code}</Badge>
            {onUnmatch === undefined ? null : <IconButton icon={Unlink} label={`Délettrer le lettrage ${match.code}`} size="sm" onClick={() => { onUnmatch(match); }} />}
          </span>
        );
      }
    }
  };

  const totalRow = (row: TotalRow) => {
    const first = shown.findIndex((column) => NUMERIC.includes(column.value));
    const lead = (first < 0 ? shown.length : first) + (selection === undefined ? 0 : 1);
    return (
      <TableRow total>
        <TableCell colSpan={lead}>{row.label}</TableCell>
        {shown.slice(first < 0 ? shown.length : first).map((column) => (
          <TableCell key={column.value} numeric={NUMERIC.includes(column.value)}>
            {column.value === "debit" ? formatMoney(row.debit) : column.value === "credit" ? formatMoney(row.credit) : column.value === "balance" ? row.balance : null}
          </TableCell>
        ))}
        {actions === undefined ? null : <TableCell />}
      </TableRow>
    );
  };

  return (
    <Table density="list" aria-label={label} scrollLabel={`Tableau : ${label}`}>
      <TableHead>
        <TableRow>
          {selection === undefined ? null : <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />}
          {shown.map((column) => (
            <TableHeaderCell key={column.value} numeric={NUMERIC.includes(column.value)}>
              {column.label}
            </TableHeaderCell>
          ))}
          {actions === undefined ? null : <TableHeaderCell>Actions</TableHeaderCell>}
        </TableRow>
      </TableHead>
      <TableBody>
        {sections.map((section) => (
          <Fragment key={section.key}>
            {section.title === undefined ? null : (
              <TableRow>
                <TableCell colSpan={width} strong className="bg-page">
                  {section.title}
                </TableCell>
              </TableRow>
            )}
            {section.lines.map((line) => (
              <TableRow key={line.id} selected={selection?.isSelected(line.id) ?? false}>
                {selection === undefined ? null : <SelectCell checked={selection.isSelected(line.id)} onToggle={() => { selection.toggle(line.id); }} label={`Sélectionner ${line.reference}, ${line.label}`} />}
                {shown.map((column) => (
                  <TableCell key={column.value} numeric={NUMERIC.includes(column.value)}>
                    {cell(column.value, line)}
                  </TableCell>
                ))}
                {actions === undefined ? null : <TableCell>{actions(line)}</TableCell>}
              </TableRow>
            ))}
            {section.total === undefined ? null : totalRow(section.total)}
          </Fragment>
        ))}
        {total === undefined ? null : totalRow(total)}
      </TableBody>
    </Table>
  );
}
