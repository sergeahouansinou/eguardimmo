import type { PreferenceType } from "@eguardimmo/shell";

const FINANCES = "Finances";
const COMPLIANCE = "Mandats et conformité";
const FOLLOW_UP = "Suivi";

const EVENTS: Readonly<Record<string, { label: string; description: string }>> = {
  "rent.overdue": { label: "Loyer impayé", description: "Quand une échéance de loyer n’est pas soldée à sa date" },
  "rent.payment_recorded": { label: "Encaissement reçu", description: "Quand un paiement est enregistré sur un bail" },
  "ownerfunds.payout_executed": { label: "Reversement effectué", description: "Quand un lot de reversements est exécuté à la banque" },
  "compliance.certificate_to_renew": { label: "Pièce de conformité à renouveler", description: "Quand une pièce approche de son échéance" },
  "messaging.message_received": { label: "Nouveau message", description: "Mandant ou locataire" },
  "maintenance.request_received": { label: "Nouvelle intervention", description: "Signalement d’un locataire" },
  "maintenance.approval_decided": { label: "Accord du mandant", description: "Réponse à une demande d’accord" },
};

const PREFIXES: readonly (readonly [string, string])[] = [
  ["rent.", FINANCES],
  ["recovery.", FINANCES],
  ["charges.", FINANCES],
  ["ownerfunds.", FINANCES],
  ["compliance.", COMPLIANCE],
  ["mandates.", COMPLIANCE],
  ["messaging.", FOLLOW_UP],
  ["maintenance.", FOLLOW_UP],
];

const GROUPS = [FINANCES, COMPLIANCE, FOLLOW_UP];
const ORDER = Object.keys(EVENTS);

const rank = (list: readonly string[], value: string): number => {
  const index = list.indexOf(value);
  return index === -1 ? list.length : index;
};

export function arrangePreferences(types: PreferenceType[]): PreferenceType[] {
  return types
    .map((type) => ({ ...type, ...EVENTS[type.type], group: PREFIXES.find(([prefix]) => type.type.startsWith(prefix))?.[1] ?? type.group }))
    .sort((a, b) => rank(GROUPS, a.group) - rank(GROUPS, b.group) || rank(ORDER, a.type) - rank(ORDER, b.type));
}
