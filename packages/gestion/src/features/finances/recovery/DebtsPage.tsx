'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, EmptyState, ExportButton, Icon, ListCard, ListFooter, ListTabs, PageHeader, SelectionBar, useSelection } from '@eguardimmo/ui';
import { Hourglass, PartyPopper, Send } from 'lucide-react';
import { useState } from 'react';
import { DebtKpis, AgeFrieze } from './DebtKpis';
import { DEBT_COLUMNS, DebtsFilterBar } from './DebtsFilterBar';
import { DebtsTable, debtKey } from './DebtsTable';
import { downloadDebts, loadAllDebts } from './debtExport';
import { DEFAULT_DEBT_FILTERS, fromSavedFilters, toDebtQuery, toSavedFilters } from './debtFilters';
import type { DebtFilterState } from './debtFilters';
import { tenantLabel } from './debtLabels';
import type { DebtRow, DebtTab } from './debtModel';
import { DEBT_TABS } from './debtModel';
import { useDebts, useRecoveryPermissions } from './hooks';
import { recoveryPaths } from './paths';
import { ReminderDialog } from './ReminderDialog';
import type { ReminderTarget } from './ReminderDialog';
import { useRecoverySource } from './source';
import { useDebounced } from './useDebounced';
import { moneyText } from '../rent/labels';
import { LinkButton, ListLoading, LoadError, errorMessage, useGestionNavigation, useNotify } from '../../locataires/kit';

const tabLabel: Record<DebtTab, string> = { current: 'Dettes en cours', plan: 'Plans d’apurement', procedure: 'Procédures', settled: 'Soldées' };
const emptyTitle: Record<DebtTab, string> = { current: 'Aucune dette en cours', plan: 'Aucun plan d’apurement', procedure: 'Aucune procédure', settled: 'Aucune dette soldée' };

export const toReminderTarget = (row: DebtRow, asOf: string): ReminderTarget => ({
  leaseId: row.leaseId,
  partyId: row.partyId,
  name: tenantLabel(row.partyName),
  leaseReference: row.leaseReference,
  hasAccount: row.hasAccount,
  remindedToday: row.reminders.lastOn === asOf,
});

export function DebtsPage() {
  const { Link } = useGestionNavigation();
  const source = useRecoverySource();
  const permissions = useRecoveryPermissions();
  const notify = useNotify();
  const [filters, setFilters] = useState<DebtFilterState>(DEFAULT_DEBT_FILTERS);
  const [currency, setCurrency] = useState<Parameters<typeof toDebtQuery>[1]>('EUR');
  const [pageNumber, setPageNumber] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(() => DEBT_COLUMNS.map((column) => column.value));
  const [reminding, setReminding] = useState<ReminderTarget[] | null>(null);
  const [exporting, setExporting] = useState(false);

  const typed = useDebounced(JSON.stringify([filters.term, filters.ageMin, filters.ageMax, filters.amountMin, filters.amountMax]), 300);
  const [term = '', ageMin = '', ageMax = '', amountMin = '', amountMax = ''] = JSON.parse(typed) as string[];
  const query = toDebtQuery({ ...filters, term, ageMin, ageMax, amountMin, amountMax }, currency, pageNumber, perPage);
  const debts = useDebts(query);
  const page = debts.data;
  const rows = page?.rows ?? [];
  const selection = useSelection(rows.map(debtKey));
  const selected = rows.filter((row) => selection.isSelected(debtKey(row)));
  const remindable = selected.filter((row) => row.outstanding.amount > 0 && row.nextStep !== null);
  const selectedTotal = selected.reduce((sum, row) => sum + row.outstanding.amount, 0);

  const served = page?.totalOutstanding.currency;
  if (served && served !== currency) setCurrency(served);

  const change = (next: DebtFilterState) => {
    setFilters(next);
    setPageNumber(1);
    selection.clear();
  };

  const remind = (chosen: readonly DebtRow[]) => {
    if (page) setReminding(chosen.map((row) => toReminderTarget(row, page.asOf)));
  };

  const exportFiltered = async () => {
    setExporting(true);
    try {
      const all = await loadAllDebts(source, query);
      downloadDebts(all.rows, all.asOf);
      notify({ title: 'Export prêt', description: `${String(all.rows.length)} ligne${all.rows.length > 1 ? 's' : ''} exportée${all.rows.length > 1 ? 's' : ''} au format CSV.` });
    } catch (error) {
      notify({ tone: 'danger', title: 'Export impossible', description: errorMessage(error) });
    } finally {
      setExporting(false);
    }
  };

  const filtered = JSON.stringify(toSavedFilters(filters, currency)) !== JSON.stringify(toSavedFilters({ ...DEFAULT_DEBT_FILTERS, tab: filters.tab, sort: filters.sort, direction: filters.direction }, currency));
  const first = page && page.total > 0 ? (page.page - 1) * page.perPage + 1 : 0;
  const last = page ? Math.min(page.page * page.perPage, page.total) : 0;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Finances' }, { label: 'Impayés et dettes' }]}
        title="Impayés et dettes"
        count={page?.summary.debts}
        subtitle="Toutes les dettes des locataires, classées par ancienneté. Chaque relance est tracée."
        actions={
          <>
            <ExportButton disabled={!page || page.total === 0 || exporting} onExport={() => { void exportFiltered(); }} />
            <LinkButton href={recoveryPaths.agedBalance} icon={Hourglass}>Balance âgée</LinkButton>
            {permissions.write ? (
              <Button disabled={remindable.length === 0} onClick={() => { remind(remindable); }}>
                <Icon icon={Send} />
                Relancer la sélection
              </Button>
            ) : null}
          </>
        }
      />
      {debts.isError ? <LoadError title={debts.error?.message ?? 'Les impayés n’ont pas pu être chargés'} /> : null}
      {!page && !debts.isError ? <ListLoading label="Chargement des impayés" /> : null}
      {page ? (
        <>
          <DebtKpis page={page} filters={filters} onAge={(range) => { change({ ...filters, ...range }); }} />
          <AgeFrieze page={page} />
          <ListCard aria-label="Liste des dettes">
            <ListTabs
              label="Vues des dettes"
              value={filters.tab}
              onValueChange={(value) => { change({ ...filters, tab: DEBT_TABS.find((tab) => tab === value) ?? 'current' }); }}
              tabs={DEBT_TABS.map((value) => ({ value, label: tabLabel[value], count: page.tabs[value] }))}
              end={
                <>
                  <LinkButton href={recoveryPaths.receivables} variant="ghost" size="sm">Créances et débiteurs</LinkButton>
                  <LinkButton href={recoveryPaths.cases} variant="ghost" size="sm">Dossiers de recouvrement</LinkButton>
                  <SavedViews screen="impayes" filters={toSavedFilters(filters, currency)} onApply={(saved) => { change(fromSavedFilters(saved, currency)); }} />
                </>
              }
            >
              <DebtsFilterBar filters={filters} page={page} currency={currency} columns={columns} onColumns={setColumns} onChange={change} />
              <SelectionBar count={selection.selectedIds.length} summary={`Total sélectionné : ${moneyText({ amount: selectedTotal, currency })}`} onClear={selection.clear}>
                {permissions.write ? (
                  <Button variant="accent" size="sm" disabled={remindable.length === 0} onClick={() => { remind(remindable); }}>Envoyer une relance</Button>
                ) : null}
                <Button variant="nav" size="sm" onClick={() => { downloadDebts(selected, page.asOf); }}>Exporter la sélection</Button>
              </SelectionBar>
              {rows.length === 0 ? (
                <EmptyState
                  icon={PartyPopper}
                  title={filtered ? 'Aucune dette ne correspond aux filtres' : emptyTitle[filters.tab]}
                  description={filtered ? 'Modifiez ou effacez les filtres.' : 'Les dettes apparaissent ici dès qu’une échéance est dépassée ou qu’un dossier change d’étape.'}
                />
              ) : (
                <DebtsTable
                  page={page}
                  filters={filters}
                  columns={columns}
                  selection={selection}
                  writable={permissions.write}
                  onSort={(sort, direction) => { change({ ...filters, sort, direction }); }}
                  onRemind={(row) => { remind([row]); }}
                />
              )}
              <ListFooter
                summary={`Affichage de ${String(first)} à ${String(last)} sur ${String(page.total)}`}
                pageSize={perPage}
                onPageSizeChange={(size) => { setPerPage(size); setPageNumber(1); selection.clear(); }}
                page={page.page}
                hasPrevious={page.page > 1}
                hasNext={last < page.total}
                onPrevious={() => { setPageNumber(page.page - 1); selection.clear(); }}
                onNext={() => { setPageNumber(page.page + 1); selection.clear(); }}
              />
            </ListTabs>
          </ListCard>
        </>
      ) : null}
      <ReminderDialog targets={reminding} onClose={() => { setReminding(null); }} onSent={() => { selection.clear(); }} />
    </>
  );
}
