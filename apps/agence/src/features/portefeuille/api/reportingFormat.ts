import { formatEuros, formatEurosExact, formatRate } from "@/lib/money";
import { formatDay } from "@/lib/dates";
import { TERMS_MISSING_LABEL, plural } from "../labels";
import type { Pill } from "../labels";
import { supportedCurrency } from "./apiMapping";
import type { ReportingAddress, ReportingDocument, ReportingFee, ReportingMandantType, ReportingMandateState, ReportingMoney, ReportingPayout, ReportingUnit } from "./reportingSchemas";

export const amountText = (money: ReportingMoney): string => formatEurosExact(money.amount, supportedCurrency(money.currency));
export const roundedAmountText = (money: ReportingMoney): string => formatEuros(money.amount, supportedCurrency(money.currency));
export const dayText = (iso: string | null): string => (iso === null ? "—" : formatDay(iso));
export const unitCountText = (count: number): string => plural(count, "lot", "lots");

export const MANDANT_TYPE_TEXT: Record<ReportingMandantType, string> = {
  individual: "Particulier",
  civil_company: "Société civile",
  joint_ownership: "Indivision",
  company: "Société",
};

export const mandantLegalText = (mandant: { type: ReportingMandantType; legal_form: { label: string | null } | null }): string =>
  mandant.legal_form?.label ?? MANDANT_TYPE_TEXT[mandant.type];

export const MANDATE_STATE_TEXT: Record<ReportingMandateState, Pill> = {
  active: { tone: "success", label: "Actif" },
  to_renew: { tone: "warning", label: "À renouveler" },
  suspended: { tone: "warning", label: "Suspendu" },
  notice: { tone: "warning", label: "Fin programmée" },
  draft: { tone: "neutral", label: "Brouillon" },
  ended: { tone: "neutral", label: "Terminé" },
};

export const MANDANT_STATE_TEXT: Record<"active" | "to_renew" | "draft" | "archived", Pill> = {
  active: MANDATE_STATE_TEXT.active,
  to_renew: MANDATE_STATE_TEXT.to_renew,
  draft: MANDATE_STATE_TEXT.draft,
  archived: { tone: "neutral", label: "Archivé" },
};

export function feeLabel(fee: ReportingFee | null): string {
  if (fee === null) return TERMS_MISSING_LABEL;
  const tax = fee.tax_mode === "incl_tax" ? " TTC" : " HT";
  if (fee.kind === "flat") return fee.flat_amount === null ? TERMS_MISSING_LABEL : `Forfait de ${amountText(fee.flat_amount)}${tax}`;
  return fee.basis_points === null ? TERMS_MISSING_LABEL : `${formatRate(fee.basis_points)}${tax}`;
}

export function feeBaseText(fee: ReportingFee | null): string {
  if (fee === null) return "";
  if (fee.kind === "flat") return "par mois";
  return fee.base === "rent_and_charges" ? "des loyers et charges encaissés" : fee.base === "rent" ? "des loyers hors charges encaissés" : "des loyers encaissés";
}

export const addressText = (address: ReportingAddress): string =>
  [address.line1, address.line2, [address.postal_code, address.city].filter(Boolean).join(" ")].filter(Boolean).join(", ");

const UNIT_TYPES: Readonly<Record<string, string>> = {
  apartment: "Appartement",
  house: "Maison",
  studio: "Studio",
  parking: "Parking",
  garage: "Garage",
  cellar: "Cave",
  commercial_premises: "Local commercial",
  office: "Bureau",
  land: "Terrain",
};

export function unitDescription(unit: ReportingUnit): string {
  const surface = unit.surface_hundredths === null ? null : `${new Intl.NumberFormat("fr-FR", { maximumFractionDigits: 2 }).format(unit.surface_hundredths / 100)} m²`;
  return [UNIT_TYPES[unit.unit_type.key], surface].filter(Boolean).join(", ") || unit.property.name;
}

export const tenantsText = (tenants: readonly { display_name: string }[]): string => tenants.map((tenant) => tenant.display_name).join(", ") || "Vacant";

export const PAYOUT_STATUS_TEXT: Record<ReportingPayout["status"], Pill> = {
  pending: { tone: "info", label: "En préparation" },
  paid: { tone: "success", label: "Versé" },
  returned: { tone: "danger", label: "Rejeté" },
};

export const payoutTitle = (payout: ReportingPayout): string => (payout.batch.number === null ? "Reversement" : `Reversement ${payout.batch.number}`);

export function payoutCaption(payout: ReportingPayout): string {
  const day = payout.executed_on ?? payout.execution_on;
  return [day === null ? null : formatDay(day), `${amountText(payout.fees_settled)} d'honoraires`, payout.bank_last4 === null ? null : `compte •••• ${payout.bank_last4}`].filter(Boolean).join(" · ");
}

export function documentTitle(document: ReportingDocument): string {
  if (document.kind === "management_report") return `Compte rendu de gestion ${document.name}`;
  const titles = { signed_mandate: "Mandat de gestion signé", mandate: "Mandat", amendment: "Avenant", diagnostic: "Diagnostic", insurance: "Assurance" } as const;
  return document.kind === "other" ? document.name : titles[document.kind];
}

export function documentCaption(document: ReportingDocument): string {
  if (document.kind === "management_report") return `PDF · publié le ${formatDay(document.date)}`;
  const date = document.kind === "signed_mandate" ? `signé le ${formatDay(document.date)}` : `ajouté le ${formatDay(document.date)}`;
  return document.kind === "other" ? date : `${document.name} · ${date}`;
}
