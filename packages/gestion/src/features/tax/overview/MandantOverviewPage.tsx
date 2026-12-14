'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Alert, Button, ColumnsMenu, EmptyState, ExportButton, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar, useSelection } from '@eguardimmo/ui';
import type { FilterToken } from '@eguardimmo/ui';
import { CalendarDays, CircleAlert, CircleCheck, CircleDot, FilePlus2, Receipt, Send, Wallet } from 'lucide-react';
import { useState } from 'react';
import { OverviewError } from '../../finances/overview/OverviewError';
import { countText, loadAllPages, pageRange } from '../../finances/overview/pages';
import { toSaved } from '../../finances/overview/saved';
import { useOverview } from '../../finances/overview/useOverview';
import { dashMoney } from '../../finances/ownerfunds/overview/format';
import { useDebounced } from '../../finances/recovery/useDebounced';
import { LinkButton, ListLoading, errorMessage, useGestionNavigation, useNotify } from '../../locataires/kit';
import { useOrgPermission } from '../../orgapi/hooks';
import { useOrgInfoSource } from '../../orgapi/source';
import { GenerateDialog } from '../GenerateDialog';
import { TAX_ROOT, useTaxMandants } from '../hooks';
import { SUPPORTED_YEAR } from '../model';
import { taxPaths } from '../paths';
import { useTaxSource } from '../source';
import { MandantTable } from './MandantTable';
import { PublishDialog } from './PublishDialog';
import { DEFAULT_MANDANT_FILTERS, MANDANT_STATES, MANDANT_TABS, fromSavedMandantFilters, mandantStateBadge, toMandantQuery } from './overviewView';
import type { MandantFilterState } from './overviewView';
import type { MandantOverview, MandantOverviewRow } from './schemas';
import { useStatementDownloads } from './useStatementDownloads';

const COLUMNS = [
  { value: 'mandant', label: 'Mandant', locked: true },
  { value: 'gross', label: 'Revenus bruts' },
  { value: 'deductible', label: 'Charges déductibles' },
  { value: 'net', label: 'Revenu net' },
  { value: 'regime', label: 'Régime' },
  { value: 'state', label: 'État' },
];
const FORMATS = [
  { value: 'pdf', label: 'PDF', description: 'Un relevé par mandant' },
  { value: 'csv', label: 'CSV', description: 'Les lignes de chaque relevé, un fichier par mandant' },
];

export function MandantOverviewPage() {
  const { Link } = useGestionNavigation();
  const source = useTaxSource();
  const { organizationId } = useOrgInfoSource();
  const notify = useNotify();
  const prepare = useOrgPermission('tax_prepare');
  const publishPermission = useOrgPermission('tax_publish');
  const exportPermission = useOrgPermission('tax_export');
  const mandants = useTaxMandants();
  const downloads = useStatementDownloads();
  const [filters, setFilters] = useState(DEFAULT_MANDANT_FILTERS);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(COLUMNS.map((column) => column.value));
  const [generating, setGenerating] = useState<readonly string[] | null>(null);
  const [publishing, setPublishing] = useState<readonly MandantOverviewRow[] | null>(null);
  const [preparing, setPreparing] = useState(false);
  const term = useDebounced(filters.q, 300);
  const query = toMandantQuery({ ...filters, q: term }, page, perPage);
  const overview = useOverview([...TAX_ROOT, 'mandant-overview', organizationId, query], () => source.overview(query));
  const data = overview.data;
  const rows = data?.data ?? [];
  const selection = useSelection(rows.map((row) => row.mandant.id));
  const selected = rows.filter((row) => selection.isSelected(row.mandant.id));
  const year = data?.meta.year ?? SUPPORTED_YEAR;
  const canGenerate = prepare.write && year === SUPPORTED_YEAR;

  const change = (next: MandantFilterState) => {
    setFilters(next);
    setPage(1);
    selection.clear();
  };

  const loadFiltered = () => loadAllPages((number, size) => source.overview(toMandantQuery(filters, number, size)));
  const exportRows = (format: 'pdf' | 'csv') => downloads.download(selected.length > 0 ? () => Promise.resolve(selected) : loadFiltered, year, format);

  const send = async () => {
    const chosen = selected.filter((row) => row.state === 'ready');
    if (selected.length > 0) {
      if (chosen.length === 0) notify({ title: 'Rien à envoyer', description: 'Aucun relevé prêt dans la sélection.', tone: 'danger' });
      else setPublishing(chosen);
      return;
    }
    setPreparing(true);
    try {
      setPublishing(await loadAllPages((number, size) => source.overview(toMandantQuery({ ...DEFAULT_MANDANT_FILTERS, year: filters.year, state: 'ready' }, number, size))));
    } catch (error) {
      notify({ title: 'Envoi impossible', description: errorMessage(error), tone: 'danger' });
    } finally {
      setPreparing(false);
    }
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Finances' }, { label: 'Fiscalité des mandants' }]}
        title="Fiscalité des mandants"
        count={data?.meta.tabs.all}
        subtitle="Revenus fonciers de l’année par mandant, prêts à reporter sur la déclaration. Chaque montant renvoie aux écritures du grand livre."
        actions={
          <>
            {exportPermission.write ? (
              <ExportButton label="Exporter les aides à la déclaration" formats={FORMATS} disabled={downloads.busy || !data || data.meta.total === 0} onExport={(format) => { void exportRows(format === 'csv' ? 'csv' : 'pdf'); }} />
            ) : null}
            {prepare.write ? (
              <Button variant="secondary" onClick={() => { setGenerating([]); }}>
                <Icon icon={FilePlus2} />
                Générer les relevés
              </Button>
            ) : null}
            {publishPermission.write ? (
              <Button disabled={preparing || !data || data.meta.kpis.ready.count === 0} onClick={() => { void send(); }}>
                <Icon icon={Send} />
                Envoyer aux mandants
              </Button>
            ) : null}
          </>
        }
      />
      {downloads.failure === null ? null : <Alert tone="danger" title="Export incomplet">{downloads.failure}</Alert>}
      {overview.error ? <OverviewError title="Impossible de charger la fiscalité" error={overview.error} onRetry={overview.retry} /> : null}
      {!data && !overview.error ? <ListLoading label="Chargement de la fiscalité" /> : null}
      {data ? (
        <>
          <MandantKpis data={data} filters={filters} onChange={change} />
          <ListCard aria-label="Liste des mandants">
            <ListTabs
              label="Vues de la fiscalité"
              value={filters.tab}
              onValueChange={(value) => { change({ ...filters, tab: MANDANT_TABS.find((tab) => tab === value) ?? 'all' }); }}
              tabs={[
                { value: 'all', label: `Exercice ${String(year)}`, count: data.meta.tabs.all },
                { value: 'to_check', label: 'À vérifier', count: data.meta.tabs.to_check },
                { value: 'sent', label: 'Envoyés', count: data.meta.tabs.sent },
              ]}
              end={
                <>
                  <LinkButton href={taxPaths.statements} variant="ghost" size="sm">Tous les relevés</LinkButton>
                  <SavedViews screen="fiscalite" filters={toSaved(filters)} onApply={(saved) => { change(fromSavedMandantFilters(saved)); }} />
                </>
              }
            >
              <MandantFilters filters={filters} data={data} columns={columns} onColumns={setColumns} onChange={change} />
              <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                {exportPermission.write ? <Button variant="nav" size="sm" disabled={downloads.busy} onClick={() => { void exportRows('pdf'); }}>Exporter la sélection (PDF)</Button> : null}
                {publishPermission.write ? <Button variant="accent" size="sm" onClick={() => { void send(); }}>Envoyer la sélection</Button> : null}
              </SelectionBar>
              {rows.length === 0 ? (
                <EmptyState
                  icon={Receipt}
                  title={data.meta.tabs.all === 0 ? `Aucun mandant pour ${String(year)}` : 'Aucun mandant ne correspond'}
                  description={data.meta.tabs.all === 0 ? 'Les mandants sous mandat pendant l’année apparaissent ici.' : 'Changez d’onglet, modifiez ou effacez les filtres.'}
                />
              ) : (
                <MandantTable
                  rows={rows}
                  year={year}
                  filters={filters}
                  columns={columns}
                  selection={selection}
                  actions={{
                    generate: canGenerate ? (row) => { setGenerating([row.mandant.id]); } : null,
                    publish: publishPermission.write ? (row) => { setPublishing([row]); } : null,
                    download: exportPermission.write ? (row, format) => { void downloads.download(() => Promise.resolve([row]), year, format); } : null,
                  }}
                  onSort={(sort, direction) => { change({ ...filters, sort, direction }); }}
                />
              )}
              <ListFooter
                {...pageRange(data.meta)}
                pageSize={perPage}
                onPageSizeChange={(size) => { setPerPage(size); setPage(1); selection.clear(); }}
                page={data.meta.page}
                onPrevious={() => { setPage(data.meta.page - 1); selection.clear(); }}
                onNext={() => { setPage(data.meta.page + 1); selection.clear(); }}
              />
            </ListTabs>
          </ListCard>
        </>
      ) : null}
      <GenerateDialog open={generating !== null} mandants={mandants.data ?? []} loading={mandants.isPending} initialSelected={generating ?? []} onClose={() => { setGenerating(null); }} />
      <PublishDialog rows={publishing} onClose={() => { setPublishing(null); selection.clear(); }} />
      {downloads.dialog}
    </>
  );
}

function MandantKpis({ data, filters, onChange }: { data: MandantOverview; filters: MandantFilterState; onChange: (next: MandantFilterState) => void }) {
  const { kpis, year } = data.meta;
  const reset = { ...DEFAULT_MANDANT_FILTERS, year: filters.year };

  return (
    <KpiGrid>
      <KpiCard label={`Revenus bruts ${String(year)}`} icon={Receipt} value={dashMoney(kpis.gross.amount)} detail={countText(kpis.gross.mandants, 'mandant', 'mandants')} onSelect={() => { onChange({ ...reset, sort: 'gross', direction: 'desc' }); }} />
      <KpiCard label="Charges déductibles" icon={Wallet} value={dashMoney(kpis.deductible.amount)} detail="travaux, assurances, taxes" onSelect={() => { onChange({ ...reset, sort: 'deductible', direction: 'desc' }); }} />
      <KpiCard label="Prêts" icon={CircleCheck} value={String(kpis.ready.count)} detail="à envoyer" selected={filters.state === 'ready'} onSelect={() => { onChange(filters.state === 'ready' ? reset : { ...reset, state: 'ready' }); }} />
      <KpiCard
        label="À vérifier"
        icon={CircleAlert}
        value={String(kpis.to_check.count)}
        detail={countText(kpis.to_check.warnings, 'point à vérifier', 'points à vérifier')}
        action="Vérifier"
        selected={filters.tab === 'to_check'}
        onSelect={() => { onChange({ ...reset, tab: 'to_check' }); }}
      />
    </KpiGrid>
  );
}

function MandantFilters({ filters, data, columns, onColumns, onChange }: {
  filters: MandantFilterState;
  data: MandantOverview;
  columns: readonly string[];
  onColumns: (visible: string[]) => void;
  onChange: (next: MandantFilterState) => void;
}) {
  const set = (patch: Partial<MandantFilterState>) => { onChange({ ...filters, ...patch }); };
  const year = String(data.meta.year);
  const status = filters.state === '' ? undefined : mandantStateBadge[filters.state].label;
  const tokens: FilterToken[] = [];
  if (filters.year !== '') tokens.push({ id: 'year', label: 'Exercice', value: filters.year, onRemove: () => { set({ year: '' }); } });
  if (status !== undefined) tokens.push({ id: 'state', label: 'Statut', value: status, onRemove: () => { set({ state: '' }); } });

  return (
    <>
      <FilterBar summary={countText(data.meta.total, 'résultat', 'résultats')} end={<ColumnsMenu columns={COLUMNS} visible={columns} onChange={onColumns} />}>
        <ListSearch label="Rechercher un mandant" placeholder="Mandant…" value={filters.q} onChange={(q) => { set({ q }); }} />
        <FilterButton label="Exercice" icon={CalendarDays} value={year}>
          <FilterOptions label="Exercice" single options={data.meta.years.map((value) => ({ value: String(value), label: String(value) }))} selected={[year]} onChange={(selected) => { set({ year: selected[0] ?? '' }); }} />
        </FilterButton>
        <FilterButton label="Statut" icon={CircleDot} value={status} onClear={() => { set({ state: '' }); }}>
          <FilterOptions
            label="Statut"
            single
            options={MANDANT_STATES.map((value) => ({ value, label: mandantStateBadge[value].label }))}
            selected={filters.state === '' ? [] : [filters.state]}
            onChange={(selected) => { set({ state: MANDANT_STATES.find((candidate) => candidate === selected[0]) ?? '' }); }}
          />
        </FilterButton>
      </FilterBar>
      <FilterTokens tokens={tokens} onClearAll={() => { onChange({ ...DEFAULT_MANDANT_FILTERS, sort: filters.sort, direction: filters.direction }); }} />
    </>
  );
}
