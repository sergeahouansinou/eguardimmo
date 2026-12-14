'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, EmptyState, ExportButton, KpiCard, KpiGrid, ListCard, ListFooter, ListTabs, PageHeader, SelectionBar, useSelection } from '@eguardimmo/ui';
import { CircleCheck, Plus, Receipt, Undo2, Wallet } from 'lucide-react';
import { useState } from 'react';
import { LinkButton, ListLoading, useGestionNavigation } from '../../../locataires/kit';
import { addDays, addMonths, monthLabel } from '../../../locataires/kit/dates';
import { OverviewError } from '../../overview/OverviewError';
import { countText, pageRange } from '../../overview/pages';
import { toSaved } from '../../overview/saved';
import { useOverview } from '../../overview/useOverview';
import { useDebounced } from '../../recovery/useDebounced';
import { ExportExpensesDialog } from '../ExportDialog';
import { CHARGES_ROOT, useChargesPermissions } from '../hooks';
import { moneyText } from '../labels';
import { ChargesGate } from '../parts/ChargesGate';
import { chargesPaths } from '../paths';
import { useChargesSource } from '../source';
import { DEFAULT_EXPENSE_COLUMNS, ExpensesFilterBar } from './ExpensesFilterBar';
import { ExpensesTable } from './ExpensesTable';
import { DEFAULT_EXPENSE_FILTERS, EXPENSE_TABS, fromSavedExpenseFilters, toExpenseQuery } from './expenseFilters';
import type { ExpenseFilterState, ExpenseTab } from './expenseFilters';
import { downloadExpenseRows, expenseKey } from './expenseView';
import type { ExpenseOverview } from './schemas';

const tabLabel: Record<ExpenseTab, string> = { all: 'Toutes', to_approve: 'À valider', to_pay: 'À payer', paid: 'Payées' };
const CSV = [{ value: 'csv', label: 'CSV', description: 'Tableur, au format du grand livre' }];

export function AgencyExpensesPage() {
  return (
    <ChargesGate>
      <ExpensesOverview />
    </ChargesGate>
  );
}

function ExpensesOverview() {
  const { Link } = useGestionNavigation();
  const source = useChargesSource();
  const permissions = useChargesPermissions();
  const [filters, setFilters] = useState(DEFAULT_EXPENSE_FILTERS);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(DEFAULT_EXPENSE_COLUMNS);
  const [exporting, setExporting] = useState(false);
  const term = useDebounced(filters.q, 300);
  const query = toExpenseQuery({ ...filters, q: term }, page, perPage);
  const overview = useOverview([...CHARGES_ROOT, 'expense-overview', query], () => source.expenseOverview(query));
  const data = overview.data;
  const rows = data?.data ?? [];
  const selection = useSelection(rows.map(expenseKey));
  const selected = rows.filter((row) => selection.isSelected(expenseKey(row)));

  const change = (next: ExpenseFilterState) => {
    setFilters(next);
    setPage(1);
    selection.clear();
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Finances' }, { label: 'Dépenses' }]}
        title="Dépenses"
        count={data?.meta.tabs.all}
        subtitle="Factures des fournisseurs payées pour le compte des mandants, avec la part à refacturer aux locataires."
        actions={
          <>
            {permissions.export ? <ExportButton formats={CSV} onExport={() => { setExporting(true); }} /> : null}
            {permissions.write ? <LinkButton href={chargesPaths.expenseNew} variant="primary" icon={Plus}>Nouvelle dépense</LinkButton> : null}
          </>
        }
      />
      {overview.error ? <OverviewError title="Impossible de charger les dépenses" error={overview.error} onRetry={overview.retry} /> : null}
      {!data && !overview.error ? <ListLoading label="Chargement des dépenses" /> : null}
      {data ? (
        <>
          <ExpenseKpis data={data} filters={filters} onChange={change} />
          <ListCard aria-label="Liste des dépenses">
            <ListTabs
              label="Vues des dépenses"
              value={filters.tab}
              onValueChange={(value) => { change({ ...filters, tab: EXPENSE_TABS.find((tab) => tab === value) ?? 'all' }); }}
              tabs={EXPENSE_TABS.map((value) => ({ value, label: tabLabel[value], count: data.meta.tabs[value] }))}
              end={
                <>
                  <LinkButton href={chargesPaths.expensePieces} variant="ghost" size="sm">Toutes les pièces</LinkButton>
                  <LinkButton href={chargesPaths.keys} variant="ghost" size="sm">Clés de répartition</LinkButton>
                  <SavedViews screen="depenses" filters={toSaved(filters)} onApply={(saved) => { change(fromSavedExpenseFilters(saved)); }} />
                </>
              }
            >
              <ExpensesFilterBar filters={filters} data={data} columns={columns} onColumns={setColumns} onChange={change} />
              <SelectionBar
                count={selection.selectedIds.length}
                summary={`Total sélectionné : ${moneyText({ amount: selected.reduce((sum, row) => sum + row.amount.amount, 0), currency: data.meta.totals.amount.currency })}`}
                onClear={selection.clear}
              >
                {permissions.export ? <Button variant="nav" size="sm" onClick={() => { downloadExpenseRows(selected, data.meta.as_of); }}>Exporter la sélection</Button> : null}
              </SelectionBar>
              {rows.length === 0 ? (
                <EmptyState
                  icon={Receipt}
                  title={data.meta.tabs.all === 0 ? 'Aucune dépense enregistrée' : 'Aucune dépense ne correspond'}
                  description={data.meta.tabs.all === 0 ? 'Saisissez la première facture payée pour un mandant.' : 'Changez d’onglet, modifiez ou effacez les filtres.'}
                />
              ) : (
                <ExpensesTable rows={rows} filters={filters} columns={columns} selection={selection} onSort={(sort, direction) => { change({ ...filters, sort, direction }); }} />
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
      <ExportExpensesDialog open={exporting} onClose={() => { setExporting(false); }} />
    </>
  );
}

function ExpenseKpis({ data, filters, onChange }: { data: ExpenseOverview; filters: ExpenseFilterState; onChange: (next: ExpenseFilterState) => void }) {
  const { kpis } = data.meta;
  const month = kpis.spent.month;
  const monthName = (monthLabel(month).split(' ')[0] ?? '').toLowerCase();
  const range = { from: `${month}-01`, to: addDays(addMonths(`${month}-01`, 1), -1) };
  const ofTab = (tab: ExpenseTab) => () => { onChange({ ...DEFAULT_EXPENSE_FILTERS, tab: filters.tab === tab ? 'all' : tab }); };

  return (
    <KpiGrid>
      <KpiCard
        label={`Dépensé en ${monthName}`}
        icon={Receipt}
        value={moneyText(kpis.spent.amount)}
        detail={countText(kpis.spent.count, 'facture', 'factures')}
        selected={filters.tab === 'paid' && filters.from === range.from && filters.to === range.to}
        onSelect={() => { onChange({ ...DEFAULT_EXPENSE_FILTERS, tab: 'paid', ...range }); }}
      />
      <KpiCard label="À payer" icon={Wallet} value={moneyText(kpis.to_pay.amount)} detail={countText(kpis.to_pay.count, 'facture', 'factures')} selected={filters.tab === 'to_pay'} onSelect={ofTab('to_pay')} />
      <KpiCard label="À valider" icon={CircleCheck} value={String(kpis.to_approve.count)} detail="par un second membre" selected={filters.tab === 'to_approve'} onSelect={ofTab('to_approve')} />
      <KpiCard label="Refacturable" icon={Undo2} value={moneyText(kpis.recoverable.amount)} detail="aux locataires" />
    </KpiGrid>
  );
}
