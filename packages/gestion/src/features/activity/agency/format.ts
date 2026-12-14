import { exactMoney } from '../../biens/agency/format';
import { subjectTypeLabel } from '../labels';
import type { ActivitySubject, ActivitySummary } from '../model';

export const OBJECT_TYPES: readonly { value: string; label: string }[] = [
  { value: 'property', label: 'Immeuble' },
  { value: 'unit', label: 'Lot' },
  { value: 'lease', label: 'Bail' },
  { value: 'mandate', label: 'Mandat' },
  { value: 'party', label: 'Contact' },
  { value: 'installment', label: 'Échéance' },
  { value: 'rent_payment', label: 'Paiement de loyer' },
  { value: 'invoice', label: 'Facture' },
  { value: 'expense', label: 'Dépense' },
  { value: 'journal_entry', label: 'Écriture comptable' },
  { value: 'bank_account', label: 'Compte bancaire' },
  { value: 'intervention', label: 'Intervention' },
  { value: 'recovery_case', label: 'Dossier d’impayé' },
  { value: 'management_report', label: 'Compte rendu de gestion' },
  { value: 'issued_document', label: 'Document émis' },
  { value: 'stored_file', label: 'Fichier' },
  { value: 'organization_member', label: 'Membre de l’équipe' },
  { value: 'planning_task', label: 'Tâche' },
  { value: 'planning_event', label: 'Événement d’agenda' },
];

export function objectText(subject: ActivitySubject): string {
  return subject.label ?? OBJECT_TYPES.find((item) => item.value === subject.type)?.label ?? subjectTypeLabel(subject.type);
}

const METHODS: Readonly<Record<string, string>> = {
  transfer: 'virement',
  cheque: 'chèque',
  cash: 'espèces',
  direct_debit: 'prélèvement',
  card: 'carte',
  charge_credit: 'avoir de charges',
  owner_account: 'compte du mandant',
};

const ROLES: Readonly<Record<string, string>> = { owner: 'Titulaire', admin: 'Administrateur', manager: 'Gestionnaire', accountant: 'Comptable' };

const EXPORTS: Readonly<Record<string, string>> = {
  expenses: 'Dépenses',
  statements: 'Décomptes de charges',
  'analytique-agence': 'Analytique',
  'revenue-expenses': 'Revenus et dépenses',
  occupancy: 'Occupation',
  profitability: 'Rentabilité',
  forecast: 'Prévisionnel',
};

const frenchDate = (value: string): string => (/^\d{4}-\d{2}-\d{2}/.test(value) ? `${value.slice(8, 10)}/${value.slice(5, 7)}/${value.slice(0, 4)}` : value);
const capitalize = (text: string): string => text.charAt(0).toUpperCase() + text.slice(1);

export function summaryText(summary: ActivitySummary | undefined): string | null {
  if (!summary) return null;
  const parts: string[] = [];
  const { amount, method, role, rows, count, from, to } = summary;
  if (role) parts.push(`${ROLES[role.old ?? ''] ?? 'Aucun rôle'} → ${ROLES[role.new ?? ''] ?? 'Aucun rôle'}`);
  if (amount) parts.push(exactMoney(amount));
  if (typeof method === 'string' && METHODS[method]) parts.push(METHODS[method]);
  const exported = EXPORTS[String(summary.type ?? summary.kind ?? '')];
  if (exported) parts.push(exported);
  if (typeof from === 'string' && typeof to === 'string') parts.push(`du ${frenchDate(from)} au ${frenchDate(to)}`);
  if (typeof rows === 'number') parts.push(`${String(rows)} ${rows > 1 ? 'lignes' : 'ligne'}`);
  if (typeof count === 'number') parts.push(`${String(count)} ${count > 1 ? 'éléments' : 'élément'}`);
  return parts.length === 0 ? null : capitalize(parts.join(', '));
}
