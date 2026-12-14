'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, CollapsingHeader, ColumnsMenu, FilterBar, ListCard, ListTabs, SegmentedControl, SelectionBar, useSelection } from '@eguardimmo/ui';
import { useRef, useState } from 'react';
import { plural } from '../../finances/recovery/debtLabels';
import { useRecoveryPermissions } from '../../finances/recovery/hooks';
import type { Currency } from '../../../format/money';
import { DEFAULT_CRITERIA, TENANT_VIEWS, criteriaFromSaved, hasFilters, tenantsQuery } from './criteria';
import type { SortKey, TenantCriteria, TenantView } from './criteria';
import { exactMoney } from './format';
import { useDebounced, useTenants } from './hooks';
import { SelectionReminder } from './SelectionReminder';
import { TenantCards } from './TenantCards';
import { TenantsBar } from './TenantsBar';
import { TenantsExport } from './TenantsExport';
import type { ExportOrigin } from './TenantsExport';
import { TenantsFilters, TenantsTokens } from './TenantsFilters';
import { TenantsHeader } from './TenantsHeader';
import { TenantsKpis } from './TenantsKpis';
import { PAGE_SIZES, TenantsFooter, TenantsListState } from './TenantsList';
import { DEFAULT_VISIBLE_COLUMNS, TENANT_COLUMNS, TenantsTable } from './TenantsTable';
import { useTenantActions } from './useTenantActions';

export const VIEW_LABELS: Record<TenantView, string> = {
  all: 'Tous',
  debt: 'En dette',
  notice: 'Préavis',
  without_insurance: 'Sans assurance',
  former: 'Anciens locataires',
  without_lease: 'Sans bail',
  to_follow: 'À suivre',
};

const DESCENDING_FIRST: readonly SortKey[] = ['rent', 'debt', 'paid_on'];
const LAYOUTS = [{ value: 'list', label: 'Liste' }, { value: 'cards', label: 'Cartes' }];

function debtTotal(rows: readonly { debt: { amount: { amount: number; currency: Currency } } | null }[]): string | null {
  const amounts = rows.flatMap((row) => (row.debt ? [row.debt.amount] : []));
  const [first] = amounts;
  if (!first || amounts.some((money) => money.currency !== first.currency)) return null;
  return `Dette : ${exactMoney({ currency: first.currency, amount: amounts.reduce((sum, money) => sum + money.amount, 0) })}`;
}

export function AgencyTenantsPage() {
  const [criteria, setCriteria] = useState<TenantCriteria>(DEFAULT_CRITERIA);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState<number>(PAGE_SIZES[0]);
  const [columns, setColumns] = useState<string[]>(DEFAULT_VISIBLE_COLUMNS);
  const [layout, setLayout] = useState('list');
  const [exporting, setExporting] = useState<ExportOrigin | null>(null);
  const [currency, setCurrency] = useState<Currency | undefined>(undefined);
  const filtersAnchor = useRef<HTMLDivElement>(null);
  const search = useDebounced(criteria.search);
  const listQuery = tenantsQuery({ ...criteria, search }, currency);
  const query = useTenants({ ...listQuery, page, per_page: perPage });
  const data = query.data;
  const loaded = data?.kpis.debt.amount.currency;
  if (loaded !== undefined && loaded !== currency) setCurrency(loaded);

  const rows = data?.data ?? [];
  const selection = useSelection(rows.map((row) => row.id));
  const chosen = rows.filter((row) => selection.isSelected(row.id));
  const canRemind = useRecoveryPermissions().write;
  const { actionsFor, dialogs } = useTenantActions();
  const total = data?.meta.total ?? 0;
  const largestDebt = Math.max(0, ...rows.map((row) => row.debt?.amount.amount ?? 0));

  const change = (patch: Partial<TenantCriteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
    selection.clear();
  };
  const reset = () => { change({ ...DEFAULT_CRITERIA, view: criteria.view }); };
  const goTo = (next: number) => {
    setPage(next);
    selection.clear();
  };
  const sortBy = (sortKey: SortKey) => {
    if (criteria.sortKey === sortKey) change({ sortDirection: criteria.sortDirection === 'asc' ? 'desc' : 'asc' });
    else change({ sortKey, sortDirection: DESCENDING_FIRST.includes(sortKey) ? 'desc' : 'asc' });
  };
  const count = data?.kpis.tenants.total;
  const openExport = () => { setExporting('list'); };

  return (
    <>
      <CollapsingHeader
        header={
          <div className="flex min-w-0 flex-col gap-3.5">
            <TenantsHeader count={count} canExport={data !== undefined} onExport={openExport} />
            {data ? <TenantsKpis kpis={data.kpis} view={criteria.view} onView={(view) => { change({ view }); }} /> : null}
          </div>
        }
        bar={
          <TenantsBar
            count={count}
            criteria={criteria}
            canExport={data !== undefined}
            onChange={change}
            onShowFilters={() => { filtersAnchor.current?.scrollIntoView({ block: 'center' }); }}
            onExport={openExport}
          />
        }
      >
        <ListCard aria-label="Liste des locataires">
          <ListTabs
            label="Filtrer les locataires"
            value={criteria.view}
            onValueChange={(next) => { change({ view: TENANT_VIEWS.find((view) => view === next) ?? 'all' }); }}
            tabs={TENANT_VIEWS.map((view) => ({ value: view, label: VIEW_LABELS[view], count: data?.counts[view] }))}
            end={
              <SavedViews
                screen="locataires"
                filters={{ ...criteria, layout }}
                onApply={(saved) => {
                  change(criteriaFromSaved(saved));
                  setLayout(saved.layout === 'cards' ? 'cards' : 'list');
                }}
              />
            }
          >
            <div ref={filtersAnchor}>
              <FilterBar
                summary={data ? plural(total, 'locataire', 'locataires') : null}
                end={
                  <>
                    {layout === 'list' ? (
                      <ColumnsMenu
                        columns={TENANT_COLUMNS.map((column) => ({ value: column.value, label: column.label, locked: column.locked ?? false }))}
                        visible={columns}
                        onChange={setColumns}
                      />
                    ) : null}
                    <SegmentedControl label="Affichage" options={LAYOUTS} value={layout} onValueChange={setLayout} />
                  </>
                }
              >
                <TenantsFilters criteria={criteria} facets={data?.facets} total={total} onChange={change} />
              </FilterBar>
            </div>
            <TenantsTokens criteria={criteria} facets={data?.facets} onChange={change} onClearAll={reset} />
            <SelectionBar count={selection.selectedIds.length} summary={debtTotal(chosen)} onClear={selection.clear}>
              {canRemind && chosen.some((row) => row.debt) ? <SelectionReminder partyIds={selection.selectedIds} onSent={selection.clear} /> : null}
              <Button variant="nav" size="sm" onClick={() => { setExporting('selection'); }}>
                Exporter la sélection
              </Button>
            </SelectionBar>
            <TenantsListState data={data} isError={query.isError} filtered={hasFilters(criteria)} onReset={reset}>
              {layout === 'cards' ? (
                <TenantCards rows={rows} selection={selection} largestDebt={largestDebt} actionsFor={actionsFor} />
              ) : (
                <TenantsTable rows={rows} visible={columns} criteria={criteria} onSort={sortBy} selection={selection} largestDebt={largestDebt} actionsFor={actionsFor} />
              )}
            </TenantsListState>
            {data && rows.length > 0 ? (
              <TenantsFooter
                meta={data.meta}
                shown={rows.length}
                page={page}
                perPage={perPage}
                onPage={goTo}
                onPerPage={(size) => { setPerPage(size); goTo(1); }}
              />
            ) : null}
          </ListTabs>
        </ListCard>
      </CollapsingHeader>
      {exporting && data ? (
        <TenantsExport
          origin={exporting}
          onClose={() => { setExporting(null); }}
          query={listQuery}
          viewLabel={VIEW_LABELS[criteria.view]}
          total={total}
          everyone={data.counts.all}
          selected={chosen}
        />
      ) : null}
      {dialogs}
    </>
  );
}
