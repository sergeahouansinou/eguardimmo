import type { BadgeTone } from "@eguardimmo/ui";
import { formatDay } from "@/lib/dates";
import type { OnlineRow } from "../schemas";
import { amount } from "../shared";
import { ONLINE_METHOD_LABELS } from "./filters";

export const onlineTenant = (row: OnlineRow): string => row.tenant.name ?? "Locataire inconnu";
export const onlineUnit = (row: OnlineRow): string => row.unit?.reference ?? row.lease.reference ?? "Aucun lot";
export const onlineDay = (row: OnlineRow): string => formatDay(row.created_at.slice(0, 10));

export function onlinePill(row: OnlineRow): { label: string; tone: BadgeTone } {
  if (row.status === "succeeded") return { label: "Payé", tone: "success" };
  if (row.status === "failed") return { label: "Échoué", tone: "danger" };
  if (row.status === "processing") return { label: "En cours", tone: "info" };
  if (row.status === "pending") return { label: "En attente du locataire", tone: "warning" };
  return { label: row.status === "expired" ? "Expiré" : "Annulé", tone: "neutral" };
}

export const ONLINE_CSV_HEADER = ["Date", "Lot", "Locataire", "Bail", "Moyen", "Montant", "Frais", "Net", "État", "Échec"];

export const onlineCsvRow = (row: OnlineRow): string[] => [
  onlineDay(row),
  onlineUnit(row),
  onlineTenant(row),
  row.lease.reference ?? "",
  ONLINE_METHOD_LABELS[row.method],
  amount(row.amount),
  row.fees === null ? "" : amount(row.fees.total),
  row.net === null ? "" : amount(row.net),
  onlinePill(row).label,
  row.failure_code ?? "",
];
