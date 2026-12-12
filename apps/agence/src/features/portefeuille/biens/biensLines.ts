import { matchesQuery } from "@/lib/text";
import { balanceMinor, bailSituation, isOperational, mandatState } from "../selectors";
import type { Portefeuille } from "../selectors";
import type { Bail, Bien, Locataire, Mandant, Mandat } from "../schemas";

export interface BienLine {
  bien: Bien;
  bail: Bail | undefined;
  tenant: Locataire | undefined;
  mandant: Mandant | undefined;
  mandat: Mandat | undefined;
}

export const SEGMENTS = ["tous", "dette", "preavis", "vacants", "renouveler"] as const;
export type Segment = (typeof SEGMENTS)[number];
export const toSegment = (value: string): Segment => SEGMENTS.find((segment) => segment === value) ?? "tous";

export type DebtFilter = "tous" | "avec" | "sans";
export type LettingFilter = "tous" | "vide" | "meuble";

export interface BienFilters {
  segment: Segment;
  search: string;
  mandantId: string;
  tenantId: string;
  city: string;
  kind: string;
  letting: LettingFilter;
  debt: DebtFilter;
}

export const NO_FILTERS: BienFilters = { segment: "tous", search: "", mandantId: "tous", tenantId: "tous", city: "toutes", kind: "tous", letting: "tous", debt: "tous" };

export function buildLines(index: Portefeuille): BienLine[] {
  const { data } = index;
  return data.biens.flatMap((bien) => {
    const mandat = index.mandat(bien.mandatId);
    if (mandat === undefined || !isOperational(mandatState(mandat, data.todayIso))) return [];
    const bail = index.currentBail(bien.id);
    return [{ bien, bail, tenant: bail ? index.locataire(bail.locataireId) : undefined, mandant: index.mandantOfBien(bien), mandat }];
  });
}

export const debtMinor = (line: BienLine): number => (line.bail ? -balanceMinor(line.bail) : 0);

const inDebt = (line: BienLine): boolean => line.bail !== undefined && bailSituation(line.bail) === "impaye";

export function inSegment(line: BienLine, segment: Segment, todayIso: string): boolean {
  if (segment === "dette") return inDebt(line);
  if (segment === "preavis") return line.bail !== undefined && bailSituation(line.bail) === "preavis";
  if (segment === "vacants") return line.bail === undefined;
  if (segment === "renouveler") return line.mandat !== undefined && mandatState(line.mandat, todayIso) === "a_renouveler";
  return true;
}

export function segmentCounts(lines: readonly BienLine[], todayIso: string): Record<Segment, number> {
  const count = (segment: Segment) => lines.filter((line) => inSegment(line, segment, todayIso)).length;
  return { tous: lines.length, dette: count("dette"), preavis: count("preavis"), vacants: count("vacants"), renouveler: count("renouveler") };
}

export function filterLines(lines: readonly BienLine[], filters: BienFilters, todayIso: string): BienLine[] {
  return lines.filter(
    (line) =>
      inSegment(line, filters.segment, todayIso) &&
      (filters.mandantId === "tous" || line.mandant?.id === filters.mandantId) &&
      (filters.tenantId === "tous" || line.tenant?.id === filters.tenantId) &&
      (filters.city === "toutes" || line.bien.city === filters.city) &&
      (filters.kind === "tous" || line.bien.kind === filters.kind) &&
      (filters.letting === "tous" || line.bail?.furnished === (filters.letting === "meuble")) &&
      (filters.debt === "tous" || inDebt(line) === (filters.debt === "avec")) &&
      matchesQuery(
        filters.search,
        line.bien.name,
        line.bien.street,
        line.bien.city,
        line.bien.postalCode,
        line.tenant?.name ?? "",
        line.mandant?.name ?? "",
        line.bail?.number ?? "",
        line.mandat?.number ?? "",
      ),
  );
}

export const lettingLabel = (bail: Bail | undefined): string => (bail ? (bail.furnished ? "Meublé" : "Vide") : "—");

const distinct = (values: readonly string[]): string[] => [...new Set(values)].sort((a, b) => a.localeCompare(b, "fr"));

export function filterOptions(lines: readonly BienLine[]) {
  return {
    mandants: [...new Map(lines.flatMap((line) => (line.mandant ? [[line.mandant.id, line.mandant.name] as const] : []))).entries()].map(([value, label]) => ({ value, label })),
    tenants: [...new Map(lines.flatMap((line) => (line.tenant ? [[line.tenant.id, line.tenant.name] as const] : []))).entries()].map(([value, label]) => ({ value, label })),
    cities: distinct(lines.map((line) => line.bien.city)),
    kinds: distinct(lines.map((line) => line.bien.kind)),
  };
}
