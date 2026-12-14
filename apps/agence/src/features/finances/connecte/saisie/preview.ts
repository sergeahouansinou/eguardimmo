import { periodLabel } from "@eguardimmo/gestion";
import type { CollectionPreview } from "../schemas";
import { amount } from "../shared";

export function matchingPreview(preview: CollectionPreview | undefined, leaseId: string, minor: number | null): CollectionPreview | null {
  if (preview?.lease.id !== leaseId) return null;
  return minor !== null && preview.amount.amount !== minor ? null : preview;
}

export function allocationLines(preview: CollectionPreview): { id: string; label: string; value: string }[] {
  return preview.allocations.map((allocation) => {
    const installment = preview.open_installments.find((open) => open.id === allocation.installment_id);
    return {
      id: allocation.installment_id,
      label: installment === undefined ? "Échéance appelée" : `Loyer de ${periodLabel(installment.period.start, installment.period.end)}`,
      value: amount(allocation.amount),
    };
  });
}

export function outcomeText(preview: CollectionPreview): { tone: "success" | "info" | "warning"; text: string } {
  const place = preview.unit?.reference ?? preview.lease.reference ?? "ce bail";
  if (preview.due_total.amount === 0) return { tone: "info", text: "Aucune échéance appelée à solder : la somme sera conservée en avance." };
  if (preview.remaining_due.amount === 0) return { tone: "success", text: `Reste dû de ${amount(preview.remaining_due)}. Les échéances appelées de ${place} seront soldées.` };
  return { tone: "warning", text: `Reste dû de ${amount(preview.remaining_due)} après ce paiement.` };
}
