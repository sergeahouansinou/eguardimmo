'use client';

import type { Query } from '@eguardimmo/api';
import { ExportDialog } from '@eguardimmo/ui';
import type { ExportChoice, ExportScope } from '@eguardimmo/ui';
import { plural } from '../../finances/recovery/debtLabels';
import { downloadCsv } from '../kit/csv';
import { errorMessage, useNotify } from '../kit/notify';
import type { TenantRow } from './api/schemas';
import { DEFAULT_EXPORT_COLUMNS, EXPORT_COLUMNS, tenantsCsv } from './exportCsv';
import { useTenancySource } from './source';

export const EXPORT_FILE_NAME = 'locataires.csv';
const FORMATS = [{ value: 'csv', label: 'CSV', description: 'Tableur, séparateur point-virgule' }];

export type ExportOrigin = 'list' | 'selection';

export interface TenantsExportProps {
  origin: ExportOrigin;
  onClose: () => void;
  query: Query;
  viewLabel: string;
  total: number;
  everyone: number;
  selected: readonly TenantRow[];
}

export function TenantsExport({ origin, onClose, query, viewLabel, total, everyone, selected }: TenantsExportProps) {
  const source = useTenancySource();
  const notify = useNotify();

  const filtered: ExportScope = { value: 'filtered', label: `Les ${plural(total, 'locataire', 'locataires')} de la vue « ${viewLabel} »`, count: total };
  const picked: ExportScope = { value: 'selected', label: `Les ${plural(selected.length, 'locataire sélectionné', 'locataires sélectionnés')}`, count: selected.length };
  const all: ExportScope = { value: 'all', label: `Tous les locataires (${String(everyone)})`, count: everyone };

  const run = async (choice: ExportChoice) => {
    onClose();
    try {
      const rows = choice.scope === 'selected' ? selected : await source.allTenants(choice.scope === 'all' ? { view: 'all' } : query);
      downloadCsv(EXPORT_FILE_NAME, tenantsCsv(rows, choice.columns));
      notify({ title: 'Export prêt', description: `${plural(rows.length, 'locataire exporté', 'locataires exportés')} dans ${EXPORT_FILE_NAME}.` });
    } catch (error) {
      notify({ tone: 'danger', title: 'Export impossible', description: errorMessage(error) });
    }
  };

  return (
    <ExportDialog
      open
      onOpenChange={(open) => { if (!open) onClose(); }}
      title="Exporter les locataires"
      description="Le fichier reprend la recherche, les filtres et le tri de la liste."
      formats={FORMATS}
      scopes={origin === 'selection' ? [picked, filtered, all] : [filtered, ...(selected.length > 0 ? [picked] : []), all]}
      columns={EXPORT_COLUMNS}
      defaultColumns={DEFAULT_EXPORT_COLUMNS}
      onExport={(choice) => { void run(choice); }}
    />
  );
}
