'use client';

import { Alert, ColumnsMenu, EmptyState, FilterBar, FilterButton, FilterOptions, FilterTokens, ListFooter, ListSearch, SelectionBar } from '@eguardimmo/ui';
import { ScrollText } from 'lucide-react';
import { BATCH_MAX } from '../api/reportingPayloads';
import { periodText, plural } from '../labels';
import { ListLoading, useGestionNavigation } from '../../locataires/kit';
import { monthOptions } from '../../finances/ownerfunds/overview/months';
import { ListExport } from '../../finances/ownerfunds/overview/ListExport';
import type { ExportColumn } from '../../finances/ownerfunds/overview/ListExport';
import { csvAmount } from '../AllReports';
import { BoardTable, generateHref } from './BoardTable';
import { lastSentText } from './text';
import { BOARD_COLUMNS, boardStatusBadge } from './useBoardList';
import type { BoardList } from './useBoardList';
import type { BoardRow } from './schemas';

const SENDING = [{ value: 'sent', label: 'Déjà envoyé' }, { value: 'never', label: 'Jamais envoyé' }];
const STATUSES = [{ value: 'to_generate', label: 'À générer' }, { value: 'draft', label: 'Brouillon' }];
const FIELDS = [{ value: 'all', label: 'Tout' }, { value: 'mandant', label: 'Mandant' }, { value: 'number', label: 'Numéro' }];

export function BoardExport({ list }: { list: BoardList }) {
  const period = periodText({ start: list.range.from, end: list.range.to });
  const columns: ExportColumn<BoardRow>[] = [
    { value: 'mandant', label: 'Mandant', cell: (row) => row.mandant.display_name },
    { value: 'period', label: 'Période', cell: () => period },
    { value: 'status', label: 'État', cell: (row) => boardStatusBadge(row.status).label },
    { value: 'collected', label: 'Loyers encaissés', cell: (row) => csvAmount(row.collected) },
    { value: 'fees', label: 'Honoraires', cell: (row) => csvAmount(row.fees) },
    { value: 'net', label: 'Net à reverser', cell: (row) => csvAmount(row.net) },
    { value: 'sent', label: 'Dernier envoi', cell: lastSentText },
  ];
  return (
    <ListExport
      title="Exporter les comptes rendus"
      label="Exporter"
      filename="comptes-rendus.csv"
      rows={list.shown}
      columns={columns}
      idOf={(row) => row.mandant.id}
      selectedIds={list.selectedIds}
    />
  );
}

export function BoardPanel({ list }: { list: BoardList }) {
  const { Link } = useGestionNavigation();
  const { filters, patch, board, inTab, shown, selectedIds, range, tab } = list;
  const pageCount = Math.max(1, Math.ceil(shown.length / list.size));
  const current = Math.min(list.page, pageCount);
  const rows = shown.slice((current - 1) * list.size, current * list.size);
  const mandants = inTab.map((row) => ({ value: row.mandant.id, label: row.mandant.display_name }));
  const mandantName = mandants.find((option) => option.value === filters.mandant)?.label ?? filters.mandant;
  const sending = SENDING.find((option) => option.value === filters.sending)?.label;
  const status = STATUSES.find((option) => option.value === filters.status)?.label;
  const period = periodText({ start: range.from, end: range.to });
  const tokens = [
    ...(filters.month === '' ? [] : [{ id: 'month', label: 'Période', value: period, onRemove: () => { patch({ month: '' }); } }]),
    ...(filters.mandant === '' ? [] : [{ id: 'mandant', label: 'Mandant', value: mandantName, onRemove: () => { patch({ mandant: '' }); } }]),
    ...(sending === undefined ? [] : [{ id: 'sending', label: 'Envoi', value: sending, onRemove: () => { patch({ sending: '' }); } }]),
    ...(status === undefined || tab === 'generated' ? [] : [{ id: 'status', label: 'Statut', value: status, onRemove: () => { patch({ status: '' }); } }]),
  ];

  return (
    <>
      <FilterBar summary={board.data ? plural(shown.length, 'résultat', 'résultats') : undefined} end={<ColumnsMenu columns={BOARD_COLUMNS} visible={list.visible} onChange={list.setVisible} />}>
        <ListSearch
          label="Rechercher un compte rendu"
          placeholder="Mandant, numéro…"
          value={filters.q}
          onChange={(q) => { patch({ q }); }}
          fields={FIELDS}
          field={filters.field}
          onFieldChange={(value) => { patch({ field: value === 'mandant' || value === 'number' ? value : 'all' }); }}
        />
        <FilterButton label="Période" value={period} {...(filters.month === '' ? {} : { onClear: () => { patch({ month: '' }); } })}>
          <FilterOptions label="Période" options={monthOptions()} selected={[list.month]} onChange={(next) => { patch({ month: next.at(-1) ?? '' }); }} single />
        </FilterButton>
        <FilterButton label="Mandant" {...(filters.mandant === '' ? {} : { value: mandantName, onClear: () => { patch({ mandant: '' }); } })}>
          <FilterOptions label="Mandant" options={mandants} selected={filters.mandant === '' ? [] : [filters.mandant]} onChange={(next) => { patch({ mandant: next.at(-1) ?? '' }); }} single />
        </FilterButton>
        <FilterButton label="Envoi" {...(sending === undefined ? {} : { value: sending, onClear: () => { patch({ sending: '' }); } })}>
          <FilterOptions label="Envoi" options={SENDING} selected={filters.sending === '' ? [] : [filters.sending]} onChange={(next) => { const value = next.at(-1); patch({ sending: value === 'sent' || value === 'never' ? value : '' }); }} single />
        </FilterButton>
        {tab === 'generated' ? null : (
          <FilterButton label="Statut" {...(status === undefined ? {} : { value: status, onClear: () => { patch({ status: '' }); } })}>
            <FilterOptions label="Statut" options={STATUSES} selected={filters.status === '' ? [] : [filters.status]} onChange={(next) => { const value = next.at(-1); patch({ status: value === 'to_generate' || value === 'draft' ? value : '' }); }} single />
          </FilterButton>
        )}
      </FilterBar>
      <FilterTokens tokens={tokens} onClearAll={() => { patch({ month: '', mandant: '', sending: '', status: '' }); }} />
      <SelectionBar count={selectedIds.length} onClear={() => { list.setSelected(new Set()); }}>
        {selectedIds.length > BATCH_MAX ? (
          <span className="font-normal">{`${String(BATCH_MAX)} comptes rendus au plus par génération`}</span>
        ) : (
          <Link href={generateHref(range, selectedIds)} className="underline underline-offset-2">Générer la sélection</Link>
        )}
      </SelectionBar>
      {board.isError ? <div className="p-4"><Alert tone="warning" title="Suivi de la période indisponible">{`${board.error?.message ?? 'Le suivi n’a pas pu être chargé.'} La liste complète reste disponible dans l’onglet « Tous les comptes rendus ».`}</Alert></div> : null}
      {!board.data && !board.isError ? <div className="p-4"><ListLoading label="Chargement du suivi de la période" /></div> : null}
      {board.data && shown.length === 0 ? (
        <div className="p-4">
          <EmptyState icon={ScrollText} title={tab === 'generated' ? 'Aucun compte rendu généré' : 'Rien à générer'} description={`Aucun mandant ne correspond pour ${period}.`} />
        </div>
      ) : null}
      {rows.length > 0 ? <BoardTable list={list} rows={rows} /> : null}
      <ListFooter
        summary={`Affichage de ${String(rows.length === 0 ? 0 : (current - 1) * list.size + 1)} à ${String((current - 1) * list.size + rows.length)} sur ${String(shown.length)}`}
        page={current}
        pageSize={list.size}
        onPageSizeChange={(size) => { list.setSize(size); list.setPage(1); }}
        hasPrevious={current > 1}
        hasNext={current < pageCount}
        onPrevious={() => { list.setPage(current - 1); }}
        onNext={() => { list.setPage(current + 1); }}
      />
    </>
  );
}
