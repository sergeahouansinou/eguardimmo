import type { Pill } from "@/features/portefeuille/labels";
import type { InspectionRow } from "../api/schemas";

export const KIND_TEXT: Record<InspectionRow["kind"], string> = { entry: "Entrée", exit: "Sortie" };

export const PERFORMER_TEXT: Record<InspectionRow["performed_by"], string> = { parties: "Les parties", agent: "Un mandataire", bailiff: "Un commissaire de justice" };

export const SIGNATURE_TEXT: Record<InspectionRow["state"], Pill> = {
  signed: { tone: "success", label: "Signé" },
  unsigned: { tone: "neutral", label: "Non signé" },
};

export const publicationText = (row: InspectionRow): string => (row.published_on === null ? "Brouillon" : "Publié");

export const performerText = (row: InspectionRow): string => [row.recorded_by?.name, PERFORMER_TEXT[row.performed_by]].filter(Boolean).join(" · ");
