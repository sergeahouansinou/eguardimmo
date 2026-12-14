import type { BadgeTone } from "@eguardimmo/ui";
import { formatDay } from "@/lib/dates";
import type { CollectionRow } from "../schemas";
import { amount, monthLabel } from "../shared";
import { METHOD_LABELS } from "./filters";

export const payerName = (row: CollectionRow): string => row.tenant?.name ?? "Locataire inconnu";

export const housingName = (row: CollectionRow): string => (row.unit === null ? (row.lease.reference ?? "Aucun lot") : `${row.unit.reference} · ${row.unit.property_name}`);

export function statePill(row: CollectionRow): { label: string; tone: BadgeTone } | null {
  if (row.state === "matched") return { label: "Rapproché", tone: "success" };
  if (row.state === "unmatched") return { label: "À rapprocher", tone: "warning" };
  return row.state === "rejected" ? { label: "Rejeté", tone: "danger" } : null;
}

export function reconcileText(method: CollectionRow["method"], tenant: string | null): string {
  const who = tenant ?? "locataire inconnu";
  const link = "aeéèêiîoôuûh".includes(who.charAt(0).toLowerCase()) ? "d’" : "de ";
  return `${METHOD_LABELS[method].toLowerCase()} ${link}${who}`;
}

export const feesText = (row: CollectionRow): string => (row.fees === null ? "—" : amount(row.fees.amount));

export function allocationText(row: CollectionRow): string {
  const parts = row.allocations.map((allocation) => `${monthLabel(allocation.period.start.slice(0, 7))} : ${amount(allocation.amount)}`);
  if (row.advance.amount > 0) parts.push(`avance : ${amount(row.advance)}`);
  return parts.join(", ") || "—";
}

export const COLLECTION_CSV_HEADER = ["Locataire", "Logement", "Bail", "Date", "Mandant", "Mode", "Référence", "Montant", "Honoraires (estimation)", "Imputation", "État", "Motif d’annulation"];

export const collectionCsvRow = (row: CollectionRow): string[] => [
  payerName(row),
  housingName(row),
  row.lease.reference ?? "",
  formatDay(row.received_on),
  row.mandant?.name ?? "",
  METHOD_LABELS[row.method],
  row.reference ?? "",
  amount(row.amount),
  row.fees === null ? "" : amount(row.fees.amount),
  allocationText(row),
  statePill(row)?.label ?? "",
  row.cancellation_reason ?? "",
];
