import { toMajorInput } from '../lib/amount';
import { toCsv } from '../lib/files';
import type { ApiMoney, PortfolioRow } from './api/schemas';
import { lettingLabel, statePill, tenantNames, typeLabel } from './format';

const major = (money: ApiMoney | undefined): string => (money ? toMajorInput(money.amount, money.currency) : '');

export const EXPORT_COLUMNS: readonly { value: string; label: string; cell: (row: PortfolioRow) => string | number }[] = [
  { value: 'reference', label: 'Bien', cell: (row) => row.unit.reference },
  { value: 'type', label: 'Type', cell: typeLabel },
  { value: 'surface', label: 'Surface (m²)', cell: (row) => (row.unit.surface_hundredths === null ? '' : String(row.unit.surface_hundredths / 100).replace('.', ',')) },
  { value: 'property', label: 'Immeuble', cell: (row) => row.unit.property.name },
  { value: 'address', label: 'Adresse', cell: (row) => row.unit.address.line1 },
  { value: 'postal_code', label: 'Code postal', cell: (row) => row.unit.address.postal_code },
  { value: 'city', label: 'Ville', cell: (row) => row.unit.address.city },
  { value: 'letting', label: 'Location', cell: (row) => (row.lease?.letting ? lettingLabel(row) : '') },
  { value: 'mandant', label: 'Mandant', cell: (row) => row.mandate?.mandant.display_name ?? '' },
  { value: 'mandate', label: 'Mandat', cell: (row) => row.mandate?.reference ?? '' },
  { value: 'tenant', label: 'Locataire', cell: tenantNames },
  { value: 'rent', label: 'Loyer charges comprises', cell: (row) => major(row.rent?.total) },
  { value: 'debt', label: 'Dette', cell: (row) => major(row.debt?.amount) },
  { value: 'currency', label: 'Devise', cell: (row) => row.rent?.total.currency ?? row.debt?.amount.currency ?? '' },
  { value: 'state', label: 'État', cell: (row) => statePill(row).label },
];

export function portfolioCsv(rows: readonly PortfolioRow[], chosen: readonly string[]): string {
  const columns = EXPORT_COLUMNS.filter((column) => chosen.includes(column.value));
  return toCsv([columns.map((column) => column.label), ...rows.map((row) => columns.map((column) => column.cell(row)))]);
}
