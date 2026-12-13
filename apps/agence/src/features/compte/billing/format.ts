import type { Currency } from "@eguardimmo/api";
import { formatMoney } from "@/features/shared/money";
import type { Entitlement, Interval, SubscriptionStatus } from "./schemas";

export const STATUS_LABELS: Readonly<Record<SubscriptionStatus, string>> = {
  trialing: "Essai gratuit",
  free: "Gratuit",
  active: "Active",
  past_due: "Paiement en retard",
  cancelling: "Résiliation programmée",
  ended: "Terminée",
};

export const STATUS_TONES: Readonly<Record<SubscriptionStatus, "info" | "success" | "warning" | "danger" | "neutral">> = {
  trialing: "info",
  free: "neutral",
  active: "success",
  past_due: "danger",
  cancelling: "warning",
  ended: "neutral",
};

export function priceLabel(amount: number, currency: Currency, interval: Interval): string {
  return `${formatMoney(amount, currency)} HT ${interval === "year" ? "par an" : "par mois"}`;
}

export function monthlyEquivalent(plan: { monthly: number; yearly: number }, currency: Currency): string {
  return `soit ${formatMoney(Math.round(plan.yearly / 12), currency)} HT par mois, au lieu de ${formatMoney(plan.monthly, currency)}`;
}

export function offeredMonths(plan: { monthly: number; yearly: number }): number {
  return plan.monthly > 0 ? Math.round(12 - plan.yearly / plan.monthly) : 0;
}

export type FeatureStyle = "card" | "detail";

const MEGABYTES_PER_GIGABYTE = 1024;

const count = (value: number, singular: string, plural: string): string => `${String(value)} ${value > 1 ? plural : singular}`;

function size(megabytes: number): string {
  if (megabytes < MEGABYTES_PER_GIGABYTE) return `${String(megabytes)} Mo`;
  return `${new Intl.NumberFormat("fr-FR", { maximumFractionDigits: 1 }).format(megabytes / MEGABYTES_PER_GIGABYTE)} Go`;
}

type Limit = { limit: number | null } | { off: true } | null;

function limitOf(entitlements: readonly Entitlement[], feature: string): Limit {
  const found = entitlements.find((entitlement) => entitlement.feature === feature);
  if (!found) return null;
  return found.enabled ? { limit: found.limit } : { off: true };
}

const limited = (value: Limit): value is { limit: number } => value !== null && "limit" in value && value.limit !== null;
const unlimited = (value: Limit): boolean => value !== null && "limit" in value && value.limit === null;

function quotaLines(entitlements: readonly Entitlement[], style: FeatureStyle): string[] {
  const tenants = limitOf(entitlements, "tenants");
  const leases = limitOf(entitlements, "leases");
  const inspections = limitOf(entitlements, "inspections");
  if (style === "detail" && unlimited(tenants) && unlimited(leases) && unlimited(inspections)) return ["Locataires, baux et états des lieux illimités"];
  const lines: string[] = [];
  if (limited(tenants) && limited(leases)) {
    const joiner = style === "detail" ? " et " : ", ";
    lines.push(`${count(tenants.limit, "locataire", "locataires")}${joiner}${count(leases.limit, "bail", "baux")}`);
  } else {
    if (limited(tenants)) lines.push(count(tenants.limit, "locataire", "locataires"));
    else if (style === "detail" && unlimited(tenants)) lines.push("Locataires illimités");
    if (limited(leases)) lines.push(count(leases.limit, "bail", "baux"));
    else if (unlimited(leases)) lines.push("Baux illimités");
  }
  if (limited(inspections)) lines.push(count(inspections.limit, "état des lieux", "états des lieux"));
  else if (style === "detail" && unlimited(inspections)) lines.push("États des lieux illimités");
  return lines;
}

export function planFeatures(entitlements: readonly Entitlement[], style: FeatureStyle): string[] {
  const detail = style === "detail";
  const lines: string[] = [];
  const properties = limitOf(entitlements, "properties");
  if (limited(properties)) lines.push(count(properties.limit, "bien", "biens"));
  else if (unlimited(properties)) lines.push("Biens illimités");
  lines.push(...quotaLines(entitlements, style));
  const storage = limitOf(entitlements, "storage_mb");
  if (limited(storage)) lines.push(`${size(storage.limit)} ${detail ? "de documents" : "d’espace"}`);
  else if (unlimited(storage)) lines.push(detail ? "Documents illimités" : "Espace illimité");
  const users = limitOf(entitlements, "users");
  if (limited(users)) lines.push(count(users.limit, "utilisateur", "utilisateurs"));
  else if (unlimited(users)) lines.push(detail ? "Utilisateurs illimités" : "Équipe illimitée");
  const signatures = limitOf(entitlements, "signatures_monthly");
  if (signatures !== null && ("off" in signatures || signatures.limit === 0)) lines.push("Sans signature");
  else if (limited(signatures)) lines.push(`${count(signatures.limit, detail ? "signature électronique" : "signature", detail ? "signatures électroniques" : "signatures")} par mois`);
  else if (unlimited(signatures)) lines.push("Signatures illimitées");
  return lines;
}

export function intervalName(interval: Interval): string {
  return interval === "year" ? "annuelle" : "mensuelle";
}

export function otherIntervalPrice(plan: { monthly: number; yearly: number }, interval: Interval, currency: Currency): string {
  return interval === "year" ? `ou ${priceLabel(plan.monthly, currency, "month")}` : `ou ${priceLabel(plan.yearly, currency, "year")}`;
}

const INVOICE_STATUS_LABELS = new Map([
  ["paid", "Payée"],
  ["open", "À payer"],
  ["draft", "Brouillon"],
  ["void", "Annulée"],
  ["uncollectible", "Irrécouvrable"],
]);

export function invoiceStatusLabel(status: string): string | null {
  return INVOICE_STATUS_LABELS.get(status) ?? null;
}

export const USAGE_LABELS: Readonly<Record<string, string>> = {
  properties: "Biens",
  tenants: "Locataires",
  leases: "Baux",
  inspections: "États des lieux",
  storage_mb: "Documents",
  users: "Collaborateurs",
  signatures_monthly: "Signatures électroniques",
};

export function usageValue(line: { used: number; limit: number | null; unit: "count" | "megabytes" }): string {
  const format = line.unit === "megabytes" ? size : (value: number) => new Intl.NumberFormat("fr-FR").format(value);
  return `${format(line.used)} / ${line.limit === null ? "illimité" : format(line.limit)}`;
}

export function usagePercent(line: { used: number; limit: number | null }): number {
  if (line.limit === null) return 0;
  return line.limit === 0 ? 100 : Math.round((line.used / line.limit) * 100);
}

export function coverageSentence(
  catalog: { plans: readonly { code: string; name: string; entitlements: readonly { feature: string; limit: number | null; enabled: boolean }[] }[] },
  currentCode: string,
  usage: readonly { feature: string; used: number }[],
): string | null {
  const used = (feature: string): number | null => usage.find((line) => line.feature === feature)?.used ?? null;
  const properties = used("properties");
  const users = used("users");
  if (properties === null || users === null) return null;
  const limit = (code: string, feature: string): number | null => catalog.plans.find((plan) => plan.code === code)?.entitlements.find((entitlement) => entitlement.feature === feature)?.limit ?? null;
  const covers = (code: string): boolean => {
    const maxProperties = limit(code, "properties");
    const maxUsers = limit(code, "users");
    return (maxProperties === null || properties <= maxProperties) && (maxUsers === null || users <= maxUsers);
  };
  const count = (value: number, singular: string, plural: string): string => `${String(value)} ${value > 1 ? plural : singular}`;
  const managed = `Vous gérez ${count(properties, "bien", "biens")} et ${count(users, "collaborateur", "collaborateurs")}`;
  const current = catalog.plans.find((plan) => plan.code === currentCode);
  if (!current) return null;
  if (covers(currentCode)) return `${managed} : la formule ${current.name} les couvre.`;
  const first = catalog.plans.find((plan) => covers(plan.code));
  const maxProperties = limit(currentCode, "properties");
  const maxUsers = limit(currentCode, "users");
  const partial = `la formule ${current.name} en couvre ${String(maxProperties ?? properties)} et ${String(maxUsers ?? users)}`;
  return `${managed} : ${partial}.${first ? ` ${first.name} les couvre tous.` : ""}`;
}
