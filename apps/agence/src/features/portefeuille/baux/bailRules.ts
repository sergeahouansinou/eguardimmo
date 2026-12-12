import { addDays, addMonths } from "@/lib/dates";
import { balanceMinor } from "../selectors";
import type { Bail } from "../schemas";

export const REVISION_WINDOW_DAYS = 60;
export const END_WINDOW_MONTHS = 6;

export function nextRevisionIso(bail: Pick<Bail, "startIso">, todayIso: string): string {
  let next = addMonths(bail.startIso, 12);
  while (next <= todayIso) next = addMonths(next, 12);
  return next;
}

export const needsRevision = (bail: Bail, todayIso: string): boolean => {
  if (bail.status !== "en_cours") return false;
  const next = nextRevisionIso(bail, todayIso);
  return next <= addDays(todayIso, REVISION_WINDOW_DAYS) && next <= bail.endIso;
};

export const endsWithinSixMonths = (bail: Bail, todayIso: string): boolean =>
  bail.status === "en_cours" && bail.endIso >= todayIso && bail.endIso <= addMonths(todayIso, END_WINDOW_MONTHS);

export const hasDebt = (bail: Bail): boolean => bail.status === "en_cours" && balanceMinor(bail) < 0;
