import { reasonLabel } from "@eguardimmo/gestion";
import type { Pill } from "@/features/portefeuille/labels";
import { formatDay } from "@/lib/dates";
import type { NoticeRow } from "../api/schemas";

export const NOTICE_STATE_TEXT: Record<NoticeRow["state"], Pill> = {
  to_validate: { tone: "warning", label: "À valider" },
  acknowledged: { tone: "info", label: "Accusé de réception posé" },
  in_progress: { tone: "warning", label: "Préavis en cours" },
  done: { tone: "neutral", label: "Terminé" },
};

export function durationText(row: NoticeRow): string {
  if (row.notice_months === null) return "—";
  const months = `${String(row.notice_months)} mois`;
  if (row.notice_request_id === null || row.reason_key === null || row.reason_key === "standard") return months;
  return `${months} (${reasonLabel(row.reason_key)})`;
}

export function reasonText(row: NoticeRow): string {
  if (row.reason_key === null || row.reason_key === "") return "—";
  return row.notice_request_id === null ? row.reason_key : reasonLabel(row.reason_key);
}

export function inspectionText(row: NoticeRow, todayIso: string): string {
  if (row.exit_inspection === null) return "À planifier";
  const { performed_on: day } = row.exit_inspection;
  return `${day > todayIso ? "Planifié" : "Réalisé"} le ${formatDay(day)}`;
}
