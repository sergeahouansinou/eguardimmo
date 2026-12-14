'use client';

import { ExportButton, ExportDialog, useToast } from '@eguardimmo/ui';
import type { ExportChoice } from '@eguardimmo/ui';
import { useState } from 'react';
import { errorMessage } from '../hooks/useCommand';
import { downloadFile } from '../lib/files';
import type { PortfolioRow } from './api/schemas';
import { portfolioQuery } from './criteria';
import type { Criteria } from './criteria';
import { EXPORT_COLUMNS, portfolioCsv } from './exportCsv';
import { usePortfolioSource } from './source';

const EXPORT_PAGE_SIZE = 100;
const FILE_NAME = 'biens-sous-mandat.csv';
const FORMATS = [{ value: 'csv', label: 'CSV', description: 'Tableur, séparateur point-virgule' }];

export interface PortfolioExportProps {
  criteria: Criteria;
  total: number;
  pageRows: readonly PortfolioRow[];
}

export function PortfolioExport({ criteria, total, pageRows }: PortfolioExportProps) {
  const source = usePortfolioSource();
  const toast = useToast();
  const [open, setOpen] = useState(false);
  const [busy, setBusy] = useState(false);

  const everything = async (): Promise<PortfolioRow[]> => {
    const rows: PortfolioRow[] = [];
    let page = 1;
    let last = 1;
    do {
      const result = await source.portfolio(portfolioQuery(criteria, page, EXPORT_PAGE_SIZE));
      rows.push(...result.data);
      last = result.meta.last_page;
      page += 1;
    } while (page <= last);
    return rows;
  };

  const run = async (choice: ExportChoice) => {
    setBusy(true);
    try {
      const rows = choice.scope === 'page' ? pageRows : await everything();
      downloadFile(FILE_NAME, portfolioCsv(rows, choice.columns));
      setOpen(false);
    } catch (error) {
      toast.show({ tone: 'danger', title: 'Export impossible', description: errorMessage(error) });
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <ExportButton formats={FORMATS} disabled={busy || total === 0} onExport={() => { setOpen(true); }} />
      <ExportDialog
        open={open}
        onOpenChange={setOpen}
        title="Exporter les biens sous mandat"
        description="Le fichier reprend la recherche, les filtres et le tri de la liste."
        formats={FORMATS}
        scopes={[
          { value: 'filtered', label: `Tous les biens filtrés (${String(total)})`, count: total },
          { value: 'page', label: `La page affichée (${String(pageRows.length)})`, count: pageRows.length },
        ]}
        columns={EXPORT_COLUMNS.map((column) => ({ value: column.value, label: column.label }))}
        onExport={(choice) => { void run(choice); }}
      />
    </>
  );
}
