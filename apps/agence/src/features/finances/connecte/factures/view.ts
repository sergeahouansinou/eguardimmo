import type { ActionableInvoice } from "@eguardimmo/gestion";
import type { BadgeTone } from "@eguardimmo/ui";
import { formatDay } from "@/lib/dates";
import type { InvoiceRow } from "../schemas";
import { amount } from "../shared";

export const recipientName = (row: InvoiceRow): string => row.recipient.name ?? "Destinataire inconnu";

export function invoiceName(row: InvoiceRow): string {
  if (row.kind === "credit_note") return row.number === null ? "Avoir" : `Avoir ${row.number}`;
  return row.number ?? "Brouillon";
}

export function invoicePill(row: InvoiceRow): { label: string; tone: BadgeTone } {
  if (row.state === "draft") return { label: "Brouillon", tone: "neutral" };
  if (row.state === "cancelled") return { label: "Annulée", tone: "neutral" };
  if (row.state === "credit_note") return { label: "Avoir", tone: "neutral" };
  if (row.state === "paid") return { label: "Réglée", tone: "success" };
  if (row.state === "overdue") return { label: "En retard", tone: "danger" };
  if (row.status === "partially_paid") return { label: "Partiellement réglée", tone: "warning" };
  return { label: row.sent_at === null ? "Émise" : "Envoyée", tone: "info" };
}

export const dayOrDash = (day: string | null): string => (day === null ? "—" : formatDay(day));

export const toInvoice = (row: InvoiceRow): ActionableInvoice => ({
  id: row.id,
  kind: row.kind,
  status: row.status,
  number: row.number,
  issuedOn: row.issued_on,
  outstanding: row.outstanding,
  sentAt: row.sent_at,
  totalGross: row.total_gross,
});

export const INVOICE_CSV_HEADER = ["Numéro", "Destinataire", "Objet", "Date", "Échéance", "HT", "TTC", "Reste dû", "État"];

export const invoiceCsvRow = (row: InvoiceRow): string[] => [
  invoiceName(row),
  recipientName(row),
  row.subject ?? "",
  dayOrDash(row.issued_on),
  dayOrDash(row.due_on),
  amount(row.total_net),
  amount(row.total_gross),
  row.outstanding === null ? "" : amount(row.outstanding),
  invoicePill(row).label,
];
