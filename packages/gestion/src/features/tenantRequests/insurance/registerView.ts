import type { BadgeTone } from '@eguardimmo/ui';
import { formatDateFr } from '../../locataires/kit/dates';
import type { RegisterRow, RegisterState } from './register';

export const registerStateLabel: Readonly<Record<RegisterState, string>> = {
  conforming: 'Conforme',
  expiring: 'Expire bientôt',
  missing: 'Manquante',
};

export function registerBadge(row: Pick<RegisterRow, 'state' | 'rejected'>): { label: string; tone: BadgeTone } {
  if (row.state === 'conforming') return { label: registerStateLabel.conforming, tone: 'success' };
  if (row.state === 'expiring') return { label: registerStateLabel.expiring, tone: 'warning' };
  return { label: row.rejected ? 'Refusée, manquante' : registerStateLabel.missing, tone: 'danger' };
}

export const tenantNames = (row: Pick<RegisterRow, 'tenants'>): string => row.tenants.map((tenant) => tenant.display_name).join(', ') || 'Locataire non renseigné';

export const addressLine = (row: Pick<RegisterRow, 'unit'>): string => row.unit.address?.line1 ?? row.unit.property.name;

export function endsOnText(row: Pick<RegisterRow, 'ends_on' | 'state'>): string {
  if (row.ends_on !== null) return formatDateFr(row.ends_on);
  return row.state === 'conforming' ? 'Sans échéance' : '—';
}

export function namesDetail(count: number, names: readonly string[]): string | undefined {
  if (names.length === 0) return undefined;
  const others = count - names.length;
  return others > 0 ? `${names.join(', ')} et ${String(others)} de plus` : names.join(', ');
}

export const REGISTER_CSV_HEADERS = ['Locataire', 'Lot', 'Adresse', 'Bail', 'Assureur', 'Échéance', 'État'] as const;

export const registerCsvRow = (row: RegisterRow): string[] => [
  tenantNames(row),
  row.unit.reference,
  addressLine(row),
  row.lease.reference,
  row.insurer ?? '',
  endsOnText(row),
  registerBadge(row).label,
];
