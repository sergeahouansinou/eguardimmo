'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, EmptyState, ExportButton, Icon, ListCard, ListFooter, ListTabs, PageHeader, SelectionBar, useSelection } from '@eguardimmo/ui';
import { Hourglass, Printer, Send } from 'lucide-react';
import { useState } from 'react';
import { flushSync } from 'react-dom';
import { downloadBalance } from './agedBalanceExport';
import { AgedBalanceFilters, BALANCE_COLUMNS } from './AgedBalanceFilters';
import { AgedBalanceKpis } from './AgedBalanceKpis';
import { AgedBalanceTable, balanceKey } from './AgedBalanceTable';
import {
  GROUPS,
  NO_FILTERS,
  filterBalance,
  fromSavedBalance,
  groupCount,
  groupRows,
  isBalanceFiltered,
  mandantChoices,
  minimumOf,
  propertyChoices,
  sortBalance,
  sumRows,
  toSavedBalance,
} from './agedBalanceView';
import type { BalanceFilters, GroupBy } from './agedBalanceView';
import { plural, tenantLabel } from './debtLabels';
import { useAgedBalance, useRecoveryPermissions } from './hooks';
import type { AgedBalance, AgedBalanceRow } from './model';
import { recoveryPaths } from './paths';
import { PrintSheet } from './PrintSheet';
import { ReminderDialog } from './ReminderDialog';
import type { ReminderTarget } from './ReminderDialog';
import { moneyText } from '../rent/labels';
import { ListLoading, LoadError, useGestionNavigation, useNotify } from '../../locataires/kit';
import { formatDateFr, todayIso } from '../../locataires/kit/dates';

const groupLabel: Record<GroupBy, string> = { tenant: 'Par locataire', mandant: 'Par mandant', property: 'Par immeuble' };

const toTarget = (row: AgedBalanceRow, asOf: string): ReminderTarget => ({
  leaseId: row.leaseId,
  partyId: row.partyId,
  name: tenantLabel(row.name),
  leaseReference: row.leaseReference,
  hasAccount: row.hasAccount,
  remindedToday: row.reminders.lastOn === asOf,
});

export function AgedBalancePage() {
  const { Link } = useGestionNavigation();
  const [filters, setFilters] = useState<BalanceFilters>(NO_FILTERS);
  const balance = useAgedBalance(filters.asOf);
  const permissions = useRecoveryPermissions();
  const notify = useNotify();
  const [by, setBy] = useState<GroupBy>('tenant');
  const [columns, setColumns] = useState<string[]>(() => BALANCE_COLUMNS.map((column) => column.value));
  const [pageNumber, setPageNumber] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [printing, setPrinting] = useState(false);
  const [reminding, setReminding] = useState<ReminderTarget[] | null>(null);

  const data = balance.data;
  const rows = data ? sortBalance(filterBalance(data.rows, filters), filters.sort, filters.direction) : [];
  const paged = by === 'tenant' && !printing;
  const pageCount = Math.max(1, Math.ceil(rows.length / perPage));
  const current = Math.min(pageNumber, pageCount);
  const visible = paged ? rows.slice((current - 1) * perPage, current * perPage) : rows;
  const selection = useSelection(visible.map(balanceKey));
  const selected = visible.filter((row) => selection.isSelected(balanceKey(row)));
  const historical = filters.asOf !== null && filters.asOf !== todayIso();

  const change = (next: BalanceFilters) => {
    setFilters(next);
    setPageNumber(1);
    selection.clear();
  };

  const exportRows = (chosen: readonly AgedBalanceRow[], source: AgedBalance) => {
    const filename = downloadBalance(chosen, source.asOf);
    notify({ title: 'Export prêt', description: `${plural(chosen.length, 'ligne', 'lignes')} dans ${filename}.` });
  };

  const remind = (chosen: readonly AgedBalanceRow[]) => {
    if (data) setReminding(chosen.map((row) => toTarget(row, data.asOf)));
  };

  const print = () => {
    flushSync(() => { setPrinting(true); });
    window.print();
    setPrinting(false);
  };

  const first = rows.length === 0 ? 0 : paged ? (current - 1) * perPage + 1 : 1;
  const last = paged ? Math.min(current * perPage, rows.length) : rows.length;
  const writable = permissions.write && !historical;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Finances' }, { label: 'Impayés et dettes', href: recoveryPaths.unpaid }, { label: 'Balance âgée' }]}
        title="Balance âgée des locataires"
        count={data ? groupCount(data.rows, 'tenant') : undefined}
        subtitle={
          data
            ? `La dette de chaque locataire répartie par ancienneté, au ${formatDateFr(data.asOf)}. Regroupez par mandant ou par immeuble pour le compte rendu.`
            : 'La dette de chaque locataire répartie par ancienneté.'
        }
        actions={
          <>
            <ExportButton label="Exporter la balance" disabled={!data || rows.length === 0} onExport={() => { if (data) exportRows(rows, data); }} />
            <Button variant="secondary" disabled={!data} onClick={print}>
              <Icon icon={Printer} />
              Imprimer
            </Button>
            {permissions.write ? (
              <Button disabled={!data || historical || rows.length === 0} onClick={() => { remind(selected.length > 0 ? selected : rows); }}>
                <Icon icon={Send} />
                Relancer les débiteurs
              </Button>
            ) : null}
          </>
        }
      />
      {historical && permissions.write ? <p className="text-caption text-fg-subtle print:hidden">Les relances partent de la situation du jour : revenez à la date du jour pour relancer.</p> : null}
      {balance.isError ? <LoadError title={balance.error?.message ?? 'La balance âgée n’a pas pu être chargée'} /> : null}
      {!balance.isError && !data ? <ListLoading label="Chargement de la balance âgée" /> : null}
      {data ? (
        <PrintSheet title={`Balance âgée des locataires, situation arrêtée le ${formatDateFr(data.asOf)}`}>
          <AgedBalanceKpis balance={data} tranche={filters.tranche} onTranche={(tranche) => { change({ ...filters, tranche }); }} />
          <ListCard aria-label="Balance âgée">
            <ListTabs
              label="Regrouper la balance"
              value={by}
              onValueChange={(value) => {
                setBy(GROUPS.find((group) => group === value) ?? 'tenant');
                setPageNumber(1);
                selection.clear();
              }}
              tabs={GROUPS.map((value) => ({ value, label: groupLabel[value], count: groupCount(data.rows, value) }))}
              end={
                <SavedViews
                  screen="balance-agee"
                  filters={toSavedBalance(filters, by)}
                  onApply={(saved) => {
                    const view = fromSavedBalance(saved);
                    setBy(view.by);
                    change(view.filters);
                  }}
                />
              }
            >
              {data.rows.length === 0 && !historical ? (
                <EmptyState icon={Hourglass} title="Aucune dette échue" description="Tous les locataires sont à jour à cette date." />
              ) : (
                <>
                  <AgedBalanceFilters
                    asOf={data.asOf}
                    filters={filters}
                    minimumInvalid={minimumOf(data.rows, filters).kind === 'invalid'}
                    mandants={mandantChoices(data.rows)}
                    properties={propertyChoices(data.rows)}
                    debtors={groupCount(rows, 'tenant')}
                    total={sumRows(rows).total}
                    columns={columns}
                    onColumns={setColumns}
                    onChange={change}
                  />
                  <SelectionBar count={selection.selectedIds.length} summary={`Total sélectionné : ${moneyText(sumRows(selected).total)}`} onClear={selection.clear}>
                    {writable ? <Button variant="accent" size="sm" onClick={() => { remind(selected); }}>Envoyer une relance</Button> : null}
                    <Button variant="nav" size="sm" onClick={() => { exportRows(selected, data); }}>Exporter la sélection</Button>
                  </SelectionBar>
                  {rows.length === 0 ? (
                    <EmptyState
                      icon={Hourglass}
                      title={isBalanceFiltered(filters) ? 'Aucune ligne ne correspond aux filtres' : 'Aucune dette échue'}
                      description={isBalanceFiltered(filters) ? 'Modifiez ou effacez les filtres.' : 'Tous les locataires sont à jour à cette date.'}
                    />
                  ) : (
                    <AgedBalanceTable
                      groups={groupRows(visible, by)}
                      by={by}
                      rows={rows}
                      filters={filters}
                      columns={columns}
                      asOf={data.asOf}
                      selection={selection}
                      writable={permissions.write}
                      onRemind={historical ? null : (row) => { remind([row]); }}
                      onSort={(sort, direction) => { change({ ...filters, sort, direction }); }}
                    />
                  )}
                  <div className="print:hidden">
                    <ListFooter
                      summary={`Affichage de ${String(first)} à ${String(last)} sur ${String(rows.length)}`}
                      pageSize={perPage}
                      onPageSizeChange={(size) => { setPerPage(size); setPageNumber(1); selection.clear(); }}
                      page={paged ? current : 1}
                      hasPrevious={paged && current > 1}
                      hasNext={paged && current < pageCount}
                      onPrevious={() => { setPageNumber(current - 1); selection.clear(); }}
                      onNext={() => { setPageNumber(current + 1); selection.clear(); }}
                    />
                  </div>
                </>
              )}
              {data.unassigned.items > 0 ? (
                <p className="px-4 py-2 text-caption text-fg-subtle">{`${plural(data.unassigned.items, 'créance sans locataire rattaché', 'créances sans locataire rattaché')}, pour ${moneyText(data.unassigned.outstanding)}, hors de ce tableau.`}</p>
              ) : null}
            </ListTabs>
          </ListCard>
        </PrintSheet>
      ) : null}
      <ReminderDialog targets={reminding} onClose={() => { setReminding(null); }} onSent={() => { selection.clear(); }} />
    </>
  );
}
