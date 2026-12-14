import type { ActionableInstallment } from "@eguardimmo/gestion";
import type { BadgeTone } from "@eguardimmo/ui";
import { formatDay } from "@/lib/dates";
import type { RentRow } from "../schemas";
import { amount, capitalize, monthLabel } from "../shared";

export const tenantName = (row: RentRow): string => row.tenant?.name ?? "Locataire inconnu";
export const unitName = (row: RentRow): string => row.unit?.reference ?? "Aucun lot";
export const placeName = (row: RentRow): string => row.unit?.address.line1 ?? row.unit?.property_name ?? "adresse inconnue";
export const periodName = (row: RentRow): string => capitalize(monthLabel(row.period.start.slice(0, 7)));
export const calledText = (row: RentRow): string => (row.status === "upcoming" ? "—" : amount(row.amounts.total));
export const outstandingText = (row: RentRow): string => (row.amounts.outstanding.amount === 0 ? "—" : amount(row.amounts.outstanding));

export function documentPill(row: RentRow): { label: string; tone: BadgeTone } | null {
  if (row.receipt !== null) return { label: "Quittance émise", tone: "success" };
  if (row.receipt_state === "pending") return { label: "Quittance à émettre", tone: "warning" };
  if (row.notice !== null) return { label: "Avis d’échéance émis", tone: "info" };
  return null;
}

export function statePill(row: RentRow): { label: string; tone: BadgeTone } {
  if (row.status === "paid") return { label: "Payé", tone: "success" };
  if (row.is_overdue) return { label: "Impayé", tone: "danger" };
  if (row.status === "partially_paid") return { label: "Partiel", tone: "warning" };
  if (row.status === "issued") return { label: "Appelé", tone: "info" };
  return { label: "À venir", tone: "neutral" };
}

export const toInstallment = (row: RentRow): ActionableInstallment => ({
  id: row.id,
  leaseId: row.lease.id,
  status: row.status,
  periodStart: row.period.start,
  periodEnd: row.period.end,
  receiptState: row.receipt_state,
  notice: row.notice,
  receipt: row.receipt,
});

export const RENT_CSV_HEADER = ["Lot", "Adresse", "Locataire", "Mandant", "Bail", "Période", "Échéance", "Appelé", "Encaissé", "Reste dû", "Document", "État"];

export const rentCsvRow = (row: RentRow): string[] => [
  unitName(row),
  placeName(row),
  tenantName(row),
  row.mandant?.name ?? "",
  row.lease.reference ?? "",
  periodName(row),
  formatDay(row.due_date),
  calledText(row),
  amount(row.amounts.collected),
  amount(row.amounts.outstanding),
  documentPill(row)?.label ?? "",
  statePill(row).label,
];
