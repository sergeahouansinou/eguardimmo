import type { ExportColumn } from '@eguardimmo/ui';
import { toCsv } from '../kit/csv';
import { formatDateFr } from '../kit/dates';
import type { TenantRow } from './api/schemas';
import { days, exactMoney, tenantKind, unitAddress, unitTitle } from './format';

export const EXPORT_COLUMNS: readonly ExportColumn[] = [
  { value: 'tenant', label: 'Locataire' },
  { value: 'unit', label: 'Logement et adresse' },
  { value: 'mandant', label: 'Mandant' },
  { value: 'rent', label: 'Loyer charges comprises' },
  { value: 'debt', label: 'Dette et ancienneté' },
  { value: 'payment', label: 'Dernier paiement' },
  { value: 'contact', label: 'Téléphone et e-mail' },
  { value: 'deposit', label: 'Dépôt de garantie' },
  { value: 'kind', label: 'Type de locataire' },
];

export const DEFAULT_EXPORT_COLUMNS = ['tenant', 'unit', 'mandant', 'rent', 'debt', 'payment'];

const cellsOf: Record<string, (row: TenantRow) => string[]> = {
  tenant: (row) => [row.display_name],
  unit: (row) => [row.unit ? unitTitle(row) : '', unitAddress(row) ?? ''],
  mandant: (row) => [row.mandant?.display_name ?? ''],
  rent: (row) => [row.rent ? exactMoney(row.rent.total) : ''],
  debt: (row) => (row.debt ? [exactMoney(row.debt.amount), days(row.debt.days_late)] : ['', '']),
  payment: (row) => [
    row.last_payment ? formatDateFr(row.last_payment.received_on) : '',
    row.last_payment?.amount ? exactMoney(row.last_payment.amount) : '',
  ],
  contact: (row) => [row.phone ?? '', row.email ?? ''],
  deposit: (row) => [row.rent?.deposit ? exactMoney(row.rent.deposit) : ''],
  kind: (row) => [tenantKind[row.kind]],
};

const headersOf: Record<string, string[]> = {
  tenant: ['Locataire'],
  unit: ['Logement', 'Adresse'],
  mandant: ['Mandant'],
  rent: ['Loyer charges comprises'],
  debt: ['Dette', 'Ancienneté'],
  payment: ['Dernier paiement', 'Montant payé'],
  contact: ['Téléphone', 'E-mail'],
  deposit: ['Dépôt de garantie'],
  kind: ['Type de locataire'],
};

export function tenantsCsv(rows: readonly TenantRow[], columns: readonly string[]): string {
  const chosen = EXPORT_COLUMNS.map((column) => column.value).filter((value) => columns.includes(value));
  return toCsv(
    chosen.flatMap((value) => headersOf[value] ?? []),
    rows.map((row) => chosen.flatMap((value) => cellsOf[value]?.(row) ?? [])),
  );
}
