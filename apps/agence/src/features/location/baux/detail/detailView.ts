import { bauxPaths } from "@eguardimmo/gestion";
import { plural } from "@/features/portefeuille/labels";
import { agenceRoutes } from "@/espace/routes";
import { daysBetween, formatDay, monthName, parseDay } from "@/lib/dates";
import type { LeaseDetail } from "../../api/schemas";

const INSURANCE_WARNING_DAYS = 60;
const REVISION_WARNING_DAYS = 60;

export interface NextAction {
  id: string;
  title: string;
  detail: string;
  badge: string | null;
  href: string;
}

export function delayText(todayIso: string, iso: string): string {
  const days = daysBetween(todayIso, iso);
  if (days < 0) return "Date dépassée";
  if (days === 0) return "Aujourd’hui";
  if (days < 60) return `Dans ${String(days)} j`;
  const today = parseDay(todayIso);
  const target = parseDay(iso);
  const months = (target.year - today.year) * 12 + target.month - today.month - (target.day < today.day ? 1 : 0);
  return `Dans ${String(months)} mois`;
}

export const noticesHref = (lease: LeaseDetail): string => (lease.next_due === null ? agenceRoutes.avisEcheance : `${agenceRoutes.avisEcheance}?mois=${lease.next_due.due_date.slice(0, 7)}`);

export const isRunning = (lease: Pick<LeaseDetail, "phase">): boolean => lease.phase === "running" || lease.phase === "notice";

export function nextActions(lease: LeaseDetail, todayIso: string, canWrite: boolean): NextAction[] {
  if (!isRunning(lease)) return [];
  const actions: NextAction[] = [];

  if (lease.debt !== null) {
    actions.push({
      id: "debt",
      title: "Relancer le loyer en retard",
      detail: `${plural(lease.debt.installments, "échéance impayée", "échéances impayées")} depuis le ${formatDay(lease.debt.oldest_due_date)}`,
      badge: `${String(lease.debt.days_late)} j`,
      href: agenceRoutes.impayes,
    });
  }
  if (canWrite && lease.next_due !== null) {
    const month = monthName(lease.next_due.due_date);
    actions.push({
      id: "notice",
      title: `Émettre l’avis ${/^[aeio]/.test(month) ? "d’" : "de "}${month}`,
      detail: `Échéance du ${formatDay(lease.next_due.due_date)}`,
      badge: delayText(todayIso, lease.next_due.due_date),
      href: noticesHref(lease),
    });
  }
  if (lease.next_revision_on !== null && daysBetween(todayIso, lease.next_revision_on) <= REVISION_WARNING_DAYS) {
    actions.push({ id: "revision", title: "Réviser le loyer", detail: `Révision du ${formatDay(lease.next_revision_on)}`, badge: delayText(todayIso, lease.next_revision_on), href: bauxPaths.detail(lease.id) });
  }
  const { state, until } = lease.insurance;
  if (state === "missing") actions.push({ id: "insurance", title: "Demander l’attestation d’assurance", detail: "Aucune attestation enregistrée", badge: null, href: "/conformite/assurances" });
  if (state === "expired" || (state === "covered" && until !== null && daysBetween(todayIso, until) <= INSURANCE_WARNING_DAYS)) {
    actions.push({
      id: "insurance",
      title: "Renouveler l’attestation d’assurance",
      detail: until === null ? "Attestation expirée" : `Valable jusqu’au ${formatDay(until)}`,
      badge: until === null ? null : delayText(todayIso, until),
      href: "/conformite/assurances",
    });
  }
  return actions;
}
