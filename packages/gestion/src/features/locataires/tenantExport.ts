import type { ExportColumn, ExportFormat } from '@eguardimmo/ui';
import { tenantKindLabel } from './TenantParts';
import { tenantNameOf } from './schemas';
import type { Tenant, Unit } from './schemas';

export const TENANT_EXPORT_FORMATS: readonly ExportFormat[] = [
  { value: 'csv', label: 'CSV', description: 'Tableau lisible par tout tableur' },
  { value: 'xls', label: 'Excel', description: 'Classeur .xlsx', unavailableReason: 'Pas encore disponible' },
  { value: 'pdf', label: 'PDF', description: 'Liste imprimable', unavailableReason: 'Pas encore disponible' },
  { value: 'zip', label: 'Relevés individuels', description: 'Un PDF par locataire, en archive ZIP', unavailableReason: 'Pas encore disponible' },
];

interface TenantExportColumn extends ExportColumn {
  cell: (tenant: Tenant, unit: Unit | undefined, debt: string) => string;
}

const COLUMNS: readonly TenantExportColumn[] = [
  { value: 'name', label: 'Locataire', cell: (tenant) => tenantNameOf(tenant) },
  { value: 'kind', label: 'Type', cell: (tenant) => tenantKindLabel(tenant.kind) },
  { value: 'email', label: 'E-mail', cell: (tenant) => tenant.email },
  { value: 'phone', label: 'Téléphone', cell: (tenant) => tenant.phone },
  { value: 'unit', label: 'Bien', cell: (_tenant, unit) => unit?.label ?? '' },
];

export function tenantExportColumns(debtLabel: string | null): readonly TenantExportColumn[] {
  return debtLabel === null ? COLUMNS : [...COLUMNS, { value: 'debt', label: debtLabel, cell: (_tenant, _unit, debt) => debt }];
}

export function tenantExportTable(
  columns: readonly TenantExportColumn[],
  chosen: readonly string[],
  tenants: readonly Tenant[],
  unitOf: (tenant: Tenant) => Unit | undefined,
  debtOf: (tenant: Tenant) => string,
): { headers: string[]; rows: string[][] } {
  const kept = columns.filter((column) => chosen.includes(column.value));
  return {
    headers: kept.map((column) => column.label),
    rows: tenants.map((tenant) => kept.map((column) => column.cell(tenant, unitOf(tenant), debtOf(tenant)))),
  };
}
