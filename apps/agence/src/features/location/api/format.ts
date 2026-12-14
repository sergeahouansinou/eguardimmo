import type { Pill } from "@/features/portefeuille/labels";
import type { ApiUnit, LeasePhase, LeaseRow, LeaseState } from "./schemas";

export const LEASE_STATE_TEXT: Record<LeaseState, Pill> = {
  up_to_date: { tone: "success", label: "En cours" },
  late: { tone: "danger", label: "Loyer en retard" },
  notice: { tone: "warning", label: "Préavis donné" },
  upcoming: { tone: "info", label: "À venir" },
  ended: { tone: "neutral", label: "Terminé" },
  draft: { tone: "neutral", label: "Brouillon" },
};

export const LEASE_PHASE_TEXT: Record<LeasePhase, Pill> = {
  draft: LEASE_STATE_TEXT.draft,
  upcoming: LEASE_STATE_TEXT.upcoming,
  running: LEASE_STATE_TEXT.up_to_date,
  notice: LEASE_STATE_TEXT.notice,
  ended: LEASE_STATE_TEXT.ended,
};

export const PAYMENT_METHOD_TEXT = { transfer: "Virement", direct_debit: "Prélèvement", card: "Carte bancaire", cheque: "Chèque", cash: "Espèces" } as const;

export function lettingText(lease: Pick<LeaseRow, "letting">): string {
  if (lease.letting === null) return "Autre";
  return lease.letting === "furnished" ? "Meublé" : "Vide";
}

export function regimeText(regimeKey: string): string {
  if (regimeKey === "fr.residential.unfurnished") return "Location vide, résidence principale";
  if (regimeKey === "fr.residential.furnished") return "Location meublée, résidence principale";
  if (regimeKey === "fr.residential.mobility") return "Bail mobilité";
  if (regimeKey === "fr.common_law") return "Bail de droit commun";
  return "Bail";
}

export const streetText = (unit: ApiUnit): string => [unit.address.line1, unit.address.line2].filter(Boolean).join(", ");

export const unitLineText = (unit: ApiUnit | null): string => (unit === null ? "Aucun lot" : `${unit.reference} · ${streetText(unit)}`);

export const names = (parties: readonly { display_name: string }[]): string => parties.map((party) => party.display_name).join(", ") || "Aucun locataire";
