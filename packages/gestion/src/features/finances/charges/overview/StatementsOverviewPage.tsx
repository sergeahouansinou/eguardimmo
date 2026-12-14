'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, ColumnsMenu, EmptyState, ExportButton, FilterBar, FilterButton, FilterOptions, FilterTokens, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar, useSelection } from '@eguardimmo/ui';
import type { FilterToken } from '@eguardimmo/ui';
import { Building2, CalendarDays, CircleDollarSign, CircleDot, FilePen, HandCoins, Plus, Split, UserRound } from 'lucide-react';
import { useState } from 'react';
import { LinkButton, ListLoading, errorMessage, useGestionNavigation, useNotify } from '../../../locataires/kit';
import { ChoiceFilter } from '../../overview/ChoiceFilter';
import { OverviewError } from '../../overview/OverviewError';
import { countText, loadAllPages, pageRange } from '../../overview/pages';
import { toSaved } from '../../overview/saved';
import { useOverview } from '../../overview/useOverview';
import { useDebounced } from '../../recovery/useDebounced';
import { CHARGES_ROOT, useChargesPermissions } from '../hooks';
import { moneyText } from '../labels';
import { ChargesGate } from '../parts/ChargesGate';
import { chargesPaths } from '../paths';
import { useChargesSource } from '../source';
import { StatementsTable } from './StatementsTable';
import { DEFAULT_STATEMENT_FILTERS, STATEMENT_FIELDS, STATEMENT_TABS, downloadStatementRows, fromSavedStatementFilters, toStatementQuery } from './statementView';
import type { StatementFilterState, StatementTab } from './statementView';
import type { StatementOverview } from './schemas';

const fieldLabel: Record<(typeof STATEMENT_FIELDS)[number], string> = { all: 'Tout', tenant: 'Locataire', unit: 'Bien', property: 'Immeuble' };
const statusLabel: Record<Exclude<StatementTab, 'all'>, string> = { draft: 'Brouillon', sent: 'Envoyé', settled: 'Réglé' };
const COLUMNS = [
  { value: 'unit', label: 'Bien et locataire', locked: true },
  { value: 'year', label: 'Exercice' },
  { value: 'provisions', label: 'Provisions versées' },
  { value: 'actual', label: 'Charges réelles' },
  { value: 'balance', label: 'Solde' },
  { value: 'state', label: 'État' },
];

export function AgencyExercisesPage() {
  return (
    <ChargesGate>
      <StatementsOverview />
    </ChargesGate>
  );
}

function StatementsOverview() {
  const { Link } = useGestionNavigation();
  const notify = useNotify();
  const source = useChargesSource();
  const permissions = useChargesPermissions();
  const [filters, setFilters] = useState(DEFAULT_STATEMENT_FILTERS);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(COLUMNS.map((column) => column.value));
  const [exporting, setExporting] = useState(false);
  const term = useDebounced(filters.q, 300);
  const query = toStatementQuery({ ...filters, q: term }, page, perPage);
  const overview = useOverview([...CHARGES_ROOT, 'statement-overview', query], () => source.statementOverview(query));
  const data = overview.data;
  const rows = data?.data ?? [];
  const selection = useSelection(rows.map((row) => row.id));
  const year = filters.year !== '' ? filters.year : data ? String(data.meta.year) : '';

  const change = (next: StatementFilterState) => {
    setFilters(next);
    setPage(1);
    selection.clear();
  };

  const exportAll = async () => {
    setExporting(true);
    try {
      const all = await loadAllPages((number, size) => source.statementOverview(toStatementQuery(filters, number, size)));
      downloadStatementRows(all, `regularisations-${year}.csv`);
      notify({ title: 'Export prêt', description: countText(all.length, 'ligne exportée.', 'lignes exportées.') });
    } catch (error) {
      notify({ title: 'Export impossible', description: errorMessage(error), tone: 'danger' });
    } finally {
      setExporting(false);
    }
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Finances' }, { label: 'Régularisation des charges' }]}
        title="Régularisation des charges"
        count={data?.meta.tabs.all}
        subtitle="Comparez les provisions versées aux charges réelles, puis envoyez le décompte à chaque locataire."
        actions={
          <>
            {permissions.export ? <ExportButton disabled={exporting || !data || data.meta.total === 0} onExport={() => { void exportAll(); }} /> : null}
            <LinkButton href={chargesPaths.keys} icon={Split}>Clés de répartition</LinkButton>
            {permissions.write ? <LinkButton href={chargesPaths.exerciseNew} variant="primary" icon={Plus}>Nouvelle régularisation</LinkButton> : null}
          </>
        }
      />
      {overview.error ? <OverviewError title="Impossible de charger les régularisations" error={overview.error} onRetry={overview.retry} /> : null}
      {!data && !overview.error ? <ListLoading label="Chargement des régularisations" /> : null}
      {data ? (
        <>
          <StatementKpis data={data} filters={filters} onChange={change} />
          <ListCard aria-label="Liste des régularisations">
            <ListTabs
              label="Vues des régularisations"
              value={filters.tab}
              onValueChange={(value) => { change({ ...filters, tab: STATEMENT_TABS.find((tab) => tab === value) ?? 'all' }); }}
              tabs={[
                { value: 'all', label: `Exercice ${year}`, count: data.meta.tabs.all },
                { value: 'draft', label: 'Brouillons', count: data.meta.tabs.draft },
                { value: 'sent', label: 'Envoyées', count: data.meta.tabs.sent },
                { value: 'settled', label: 'Réglées', count: data.meta.tabs.settled },
              ]}
              end={
                <>
                  <LinkButton href={chargesPaths.exerciseList} variant="ghost" size="sm">Exercices</LinkButton>
                  <LinkButton href={chargesPaths.expenses} variant="ghost" size="sm">Dépenses</LinkButton>
                  <SavedViews screen="charges" filters={toSaved(filters)} onApply={(saved) => { change(fromSavedStatementFilters(saved)); }} />
                </>
              }
            >
              <StatementFilters filters={filters} data={data} year={year} columns={columns} onColumns={setColumns} onChange={change} />
              <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                {permissions.export ? (
                  <Button variant="nav" size="sm" onClick={() => { downloadStatementRows(rows.filter((row) => selection.isSelected(row.id)), `regularisations-selection-${year}.csv`); }}>Exporter la sélection</Button>
                ) : null}
              </SelectionBar>
              {rows.length === 0 ? (
                <EmptyState
                  icon={CircleDollarSign}
                  title={data.meta.tabs.all === 0 ? `Aucune régularisation pour ${year}` : 'Aucune régularisation ne correspond'}
                  description={data.meta.tabs.all === 0 ? 'Les décomptes apparaissent dès qu’un exercice de charges est calculé.' : 'Changez d’onglet, modifiez ou effacez les filtres.'}
                />
              ) : (
                <StatementsTable rows={rows} filters={filters} columns={columns} selection={selection} onSort={(sort, direction) => { change({ ...filters, sort, direction }); }} />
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
    </>
  );
}

function StatementKpis({ data, filters, onChange }: { data: StatementOverview; filters: StatementFilterState; onChange: (next: StatementFilterState) => void }) {
  const { kpis, year } = data.meta;
  const byBalance = (direction: 'asc' | 'desc') => () => { onChange({ ...filters, tab: 'all', sort: 'balance', direction }); };

  return (
    <KpiGrid>
      <KpiCard
        label={`Régularisations ${String(year)}`}
        icon={CircleDollarSign}
        value={String(kpis.statements.count)}
        detail={`${countText(kpis.statements.sent, 'envoyée', 'envoyées')}, ${countText(kpis.statements.settled, 'réglée', 'réglées')}`}
        onSelect={() => { onChange({ ...DEFAULT_STATEMENT_FILTERS, year: filters.year }); }}
      />
      <KpiCard label="À réclamer" icon={HandCoins} tone="danger" value={moneyText(kpis.to_claim.amount)} detail={countText(kpis.to_claim.count, 'locataire', 'locataires')} onSelect={byBalance('desc')} />
      <KpiCard label="À rembourser" icon={HandCoins} value={moneyText({ ...kpis.to_refund.amount, amount: Math.abs(kpis.to_refund.amount.amount) })} detail={countText(kpis.to_refund.count, 'locataire', 'locataires')} onSelect={byBalance('asc')} />
      <KpiCard
        label="Brouillons"
        icon={FilePen}
        value={String(kpis.drafts.count)}
        detail={kpis.drafts.units.join(', ') || 'Aucun'}
        selected={filters.tab === 'draft'}
        onSelect={() => { onChange({ ...filters, tab: filters.tab === 'draft' ? 'all' : 'draft' }); }}
      />
    </KpiGrid>
  );
}

function StatementFilters({ filters, data, year, columns, onColumns, onChange }: {
  filters: StatementFilterState;
  data: StatementOverview;
  year: string;
  columns: readonly string[];
  onColumns: (visible: string[]) => void;
  onChange: (next: StatementFilterState) => void;
}) {
  const set = (patch: Partial<StatementFilterState>) => { onChange({ ...filters, ...patch }); };
  const { properties, mandants } = data.meta.choices;
  const years = [...new Set([data.meta.year, ...data.meta.years])].sort((a, b) => b - a);
  const status = filters.tab === 'all' ? undefined : statusLabel[filters.tab];
  const tokens: FilterToken[] = [];
  if (filters.year !== '') tokens.push({ id: 'year', label: 'Exercice', value: filters.year, onRemove: () => { set({ year: '' }); } });
  if (filters.property !== '') tokens.push({ id: 'property', label: 'Immeuble', value: properties.find((choice) => choice.id === filters.property)?.label ?? 'Immeuble', onRemove: () => { set({ property: '' }); } });
  if (filters.mandant !== '') tokens.push({ id: 'mandant', label: 'Mandant', value: mandants.find((choice) => choice.id === filters.mandant)?.label ?? 'Mandant', onRemove: () => { set({ mandant: '' }); } });
  if (status !== undefined) tokens.push({ id: 'status', label: 'Statut', value: status, onRemove: () => { set({ tab: 'all' }); } });

  return (
    <>
      <FilterBar summary={countText(data.meta.total, 'résultat', 'résultats')} end={<ColumnsMenu columns={COLUMNS} visible={columns} onChange={onColumns} />}>
        <ListSearch
          label="Rechercher une régularisation"
          placeholder="Bien, locataire, immeuble…"
          value={filters.q}
          onChange={(q) => { set({ q }); }}
          fields={STATEMENT_FIELDS.map((value) => ({ value, label: fieldLabel[value] }))}
          field={filters.in}
          onFieldChange={(field) => { set({ in: STATEMENT_FIELDS.find((candidate) => candidate === field) ?? 'all' }); }}
        />
        <FilterButton label="Exercice" icon={CalendarDays} value={year}>
          <FilterOptions label="Exercice" single options={years.map((value) => ({ value: String(value), label: String(value) }))} selected={[year]} onChange={(selected) => { set({ year: selected[0] ?? '' }); }} />
        </FilterButton>
        <ChoiceFilter label="Immeuble ou adresse" icon={Building2} choices={properties} value={filters.property} empty="Aucun immeuble concerné." onChange={(property) => { set({ property }); }} />
        <ChoiceFilter label="Mandant" icon={UserRound} choices={mandants} value={filters.mandant} empty="Aucun mandant concerné." onChange={(mandant) => { set({ mandant }); }} />
        <FilterButton label="Statut" icon={CircleDot} value={status} onClear={() => { set({ tab: 'all' }); }}>
          <FilterOptions
            label="Statut"
            single
            options={Object.entries(statusLabel).map(([value, label]) => ({ value, label }))}
            selected={filters.tab === 'all' ? [] : [filters.tab]}
            onChange={(selected) => { set({ tab: STATEMENT_TABS.find((candidate) => candidate === selected[0]) ?? 'all' }); }}
          />
        </FilterButton>
      </FilterBar>
      <FilterTokens tokens={tokens} onClearAll={() => { onChange({ ...DEFAULT_STATEMENT_FILTERS, sort: filters.sort, direction: filters.direction }); }} />
    </>
  );
}
