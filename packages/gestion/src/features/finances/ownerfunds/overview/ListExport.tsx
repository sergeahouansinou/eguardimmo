'use client';

import { ExportButton, ExportDialog } from '@eguardimmo/ui';
import type { ExportChoice } from '@eguardimmo/ui';
import { useState } from 'react';
import { useNotify } from '../../../locataires/kit';
import { downloadCsv, toCsv } from '../../../locataires/kit/csv';

export interface ExportColumn<T> {
  value: string;
  label: string;
  cell: (row: T) => string;
}

const FORMATS = [{ value: 'csv', label: 'CSV', description: 'Tableur, séparateur point-virgule' }];

export function ListExport<T>({
  title,
  filename,
  rows,
  columns,
  idOf,
  selectedIds = [],
  label,
  disabled = false,
}: {
  title: string;
  filename: string;
  rows: readonly T[];
  columns: readonly ExportColumn<T>[];
  idOf: (row: T) => string;
  selectedIds?: readonly string[];
  label?: string;
  disabled?: boolean;
}) {
  const notify = useNotify();
  const [open, setOpen] = useState(false);
  const selected = rows.filter((row) => selectedIds.includes(idOf(row)));

  const run = (choice: ExportChoice) => {
    const chosen = choice.scope === 'selection' ? selected : rows;
    const kept = columns.filter((column) => choice.columns.includes(column.value));
    downloadCsv(filename, toCsv(kept.map((column) => column.label), chosen.map((row) => kept.map((column) => column.cell(row)))));
    setOpen(false);
    notify({ title: 'Export prêt', description: `${String(chosen.length)} ligne${chosen.length > 1 ? 's' : ''} dans ${filename}.` });
  };

  return (
    <>
      <ExportButton formats={FORMATS} disabled={disabled || rows.length === 0} {...(label === undefined ? {} : { label })} onExport={() => { setOpen(true); }} />
      <ExportDialog
        open={open}
        onOpenChange={setOpen}
        title={title}
        description="Le fichier reprend les lignes affichées, avec les filtres en cours."
        formats={FORMATS}
        scopes={[
          { value: 'all', label: 'Lignes affichées', count: rows.length },
          ...(selected.length > 0 ? [{ value: 'selection', label: 'Sélection', count: selected.length }] : []),
        ]}
        columns={columns.map(({ value, label: text }) => ({ value, label: text }))}
        onExport={run}
      />
    </>
  );
}
