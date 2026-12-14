'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Alert, Button, ColumnsMenu, EmptyState, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar } from '@eguardimmo/ui';
import type { SelectionState } from '@eguardimmo/ui';
import { Landmark, Send } from 'lucide-react';
import { useState } from 'react';
import { BatchesCard } from './BatchesCard';
import { HoldsCard } from './HoldsCard';
import { PlaceHoldDialog } from './PlaceHoldDialog';
import type { HoldTarget } from './PlaceHoldDialog';
import { useAttemptKey } from './attemptKey';
import { useCreateBatch, useOwnerFundsPermissions, usePartyNames, usePayoutPreview } from './hooks';
import { moneyText, plural } from './labels';
import { ownerFundsPaths } from './paths';
import { sumMoney } from './totals';
import { ActionError, OwnerFundsGate, RoleNotice } from './parts';
import { basisText } from './overview/format';
import { useFeesOverview, usePayoutsOverview } from './overview/hooks';
import { ListExport } from './overview/ListExport';
import type { ExportColumn } from './overview/ListExport';
import { currentMonth, lowerMonth, monthOptions } from './overview/months';
import { PayoutHistoryTab } from './overview/PayoutHistoryTab';
import { PAYOUT_TABS, readPayoutFilters } from './overview/payoutFilters';
import type { PayoutViewFilters } from './overview/payoutFilters';
import { DEFAULT_PAYOUT_COLUMNS, PAYOUT_COLUMNS, PayoutLinesTable } from './overview/PayoutLinesTable';
import { AMOUNT_FILTERS, STATE_LABEL, amountText, bankText, filterLines, isReversible, payoutLines } from './overview/payoutLines';
import type { PayoutLine } from './overview/payoutLines';
import type { PayoutsOverview } from './overview/schemas';
import { ListLoading, LoadError, noticeAfterNavigation, useGestionNavigation } from '../../locataires/kit';
import { formatDateFr, monthLabel } from '../../locataires/kit/dates';
import { links } from '../../locataires/kit/links';

const PREVIEW_LIMIT = 50;

const SEARCH_FIELDS = [
  { value: 'all', label: 'Tout' },
  { value: 'mandant', label: 'Mandant' },
  { value: 'account', label: 'Compte' },
  { value: 'reference', label: 'Référence' },
];

const EXPORT_COLUMNS: ExportColumn<PayoutLine>[] = [
  { value: 'mandant', label: 'Mandant', cell: (line) => line.name },
  { value: 'units', label: 'Lots', cell: (line) => (line.units === null ? '' : String(line.units)) },
  { value: 'collected', label: 'Encaissé', cell: (line) => amountText(line.collected) },
  { value: 'fees', label: 'Honoraires', cell: (line) => amountText(line.fees) },
  { value: 'net', label: 'À reverser', cell: (line) => amountText(line.net) },
  { value: 'bank', label: 'Compte', cell: (line) => bankText(line.bankLast4) },
  { value: 'date', label: 'Date prévue', cell: (line) => formatDateFr(line.scheduledOn) },
  { value: 'state', label: 'État', cell: (line) => line.stateLabel },
];

export function PayoutsPage() {
  return (
    <OwnerFundsGate>
      <PayoutsContent />
    </OwnerFundsGate>
  );
}

function initialFilters(search: URLSearchParams): PayoutViewFilters {
  const tab = search.get('onglet') === 'reverses' ? 'history' : search.get('onglet') === 'bloques' ? 'blocked' : 'to_pay';
  return readPayoutFilters({ tab, mandant: search.get('mandant') ?? '' });
}

function PayoutsContent() {
  const { Link, push, search } = useGestionNavigation();
  const permissions = useOwnerFundsPermissions();
  const [filters, setFilters] = useState<PayoutViewFilters>(() => initialFilters(search));
  const [columns, setColumns] = useState(DEFAULT_PAYOUT_COLUMNS);
  const [page, setPage] = useState(1);
  const [size, setSize] = useState(25);
  const month = filters.month === '' ? currentMonth() : filters.month;
  const overview = usePayoutsOverview(month);
  const fees = useFeesOverview({ month });
  const preview = usePayoutPreview(PREVIEW_LIMIT);
  const create = useCreateBatch();
  const keyFor = useAttemptKey();
  const accounts = preview.data?.accounts ?? [];
  const known = new Set(overview.data?.rows.map((row) => row.mandant.id) ?? []);
  const settled = overview.data !== undefined || overview.isError;
  const names = usePartyNames(settled ? accounts.filter((account) => !known.has(account.mandantId)).map((account) => account.mandantId) : []);
  const [chosen, setChosen] = useState<ReadonlySet<string> | null>(null);
  const [failure, setFailure] = useState<unknown>(null);
  const [holdTarget, setHoldTarget] = useState<HoldTarget | null>(null);

  const lines = settled && preview.data ? payoutLines(overview.data?.rows ?? null, accounts, names) : [];
  const selected = chosen ?? new Set(accounts.filter(isReversible).map((account) => account.mandantId));
  const picked = lines.filter((line) => selected.has(line.id));
  const toPay = sumMoney(picked.flatMap((line) => (line.net ? [line.net] : [])));
  const feesKept = sumMoney(picked.flatMap((line) => (line.account ? [line.account.feesDue] : [])));
  const tab = filters.tab === 'blocked' ? 'blocked' : 'to_pay';
  const shown = filterLines(lines, tab, filters);
  const activeCount = (kind: 'to_pay' | 'blocked') => lines.filter((line) => (line.state === 'blocked') === (kind === 'blocked') && line.state !== 'nothing_due').length;
  const shownSelected = shown.filter((line) => selected.has(line.id)).length;
  const selectionState: SelectionState = shownSelected === 0 ? 'none' : shownSelected === shown.length ? 'all' : 'some';

  const current = Math.min(page, Math.max(1, Math.ceil(shown.length / size)));
  const rows = shown.slice((current - 1) * size, current * size);

  const patch = (changes: Partial<PayoutViewFilters>) => {
    setFilters((previous) => ({ ...previous, ...changes }));
    setPage(1);
  };
  const toggle = (id: string) => {
    const next = new Set(selected);
    if (!next.delete(id)) next.add(id);
    setChosen(next);
  };
  const toggleAll = () => {
    const next = new Set(selected);
    for (const line of shown) {
      if (selectionState === 'all') next.delete(line.id);
      else next.add(line.id);
    }
    setChosen(next);
  };

  const prepare = async () => {
    const ordered = accounts.map((account) => account.mandantId);
    const ids = [...ordered.filter((id) => selected.has(id)), ...picked.map((line) => line.id).filter((id) => !ordered.includes(id))];
    setFailure(null);
    try {
      const batch = await create.mutateAsync({ mandantIds: ids, key: keyFor(ids.join('|')) });
      noticeAfterNavigation({ title: 'Lot préparé', description: 'Vérifiez les mandants inclus puis validez le lot.' });
      push(ownerFundsPaths.batch(batch.id));
    } catch (error) {
      setFailure(error);
    }
  };

  const groups = [
    { id: 'month', label: 'Période', value: filters.month, options: monthOptions(), set: (value: string) => { patch({ month: value }); } },
    ...(tab === 'blocked'
      ? []
      : [{ id: 'state', label: 'Statut', value: filters.state, options: (['to_pay', 'in_batch', 'pending', 'nothing_due'] as const).map((value) => ({ value, label: STATE_LABEL[value] })), set: (value: string) => { patch({ state: readPayoutFilters({ state: value }).state }); } }]),
    { id: 'mandant', label: 'Mandant', value: filters.mandant, options: lines.map((line) => ({ value: line.id, label: line.name })), set: (value: string) => { patch({ mandant: readPayoutFilters({ mandant: value }).mandant }); } },
    ...(tab === 'blocked'
      ? []
      : [{ id: 'reversible', label: 'Reversibilité', value: filters.reversible, options: [{ value: 'yes', label: 'Reversibles' }, { value: 'no', label: 'Non reversibles' }], set: (value: string) => { patch({ reversible: readPayoutFilters({ reversible: value }).reversible }); } }]),
    { id: 'amount', label: 'Montant', value: filters.amount, options: AMOUNT_FILTERS.map(({ value, label }) => ({ value, label })), set: (value: string) => { patch({ amount: readPayoutFilters({ amount: value }).amount }); } },
  ];
  const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? group.value;
  const ready = settled && preview.data !== undefined;
  const loadError = preview.isError ? preview.error : null;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Finances' }, { label: 'Reversements' }]}
        title="Reversements"
        subtitle={`Loyers de ${lowerMonth(month)} à reverser à vos mandants, honoraires déduits.${overview.data?.kpis.to_pay.scheduled_on ? ` Prochains virements prévus le ${formatDateFr(overview.data.kpis.to_pay.scheduled_on)}.` : ''}`}
        actions={
          <>
            <ListExport title="Exporter les reversements" filename="reversements.csv" rows={shown} columns={EXPORT_COLUMNS} idOf={(line) => line.id} selectedIds={chosen ? [...chosen] : []} disabled={filters.tab === 'history'} />
            <Button variant="secondary" asChild>
              <Link href={ownerFundsPaths.requests}>Changements d’IBAN</Link>
            </Button>
            {permissions.prepare ? (
              <Button loading={create.isPending} disabled={picked.length === 0} onClick={() => { void prepare(); }}>
                <Icon icon={Send} />
                Préparer le lot de virements
              </Button>
            ) : null}
          </>
        }
      />
      {overview.data && overview.data.unpaid.installments > 0 ? <UnpaidAlert unpaid={overview.data.unpaid} /> : null}
      {failure === null ? null : <ActionError title="Lot non préparé" error={failure} />}
      {ready && overview.data ? (
        <KpiGrid>
          <KpiCard
            label="À reverser"
            value={toPay ? moneyText(toPay) : '—'}
            detail={`${plural(picked.length, 'mandant sélectionné', 'mandants sélectionnés')}${overview.data.kpis.to_pay.scheduled_on ? `, le ${formatDateFr(overview.data.kpis.to_pay.scheduled_on)}` : ''}`}
          />
          <KpiCard
            label="Honoraires retenus"
            value={feesKept ? moneyText(feesKept) : '—'}
            detail={fees.data?.schedule?.basis_points != null ? `${basisText(fees.data.schedule.basis_points)} ${fees.data.schedule.tax_mode === 'incl_tax' ? 'TTC' : 'HT'} des loyers encaissés` : 'Déduits des mandants sélectionnés'}
          />
          <KpiCard
            label="Dernier lot"
            value={formatDateFr(overview.data.kpis.last_run?.executed_on)}
            detail={overview.data.kpis.last_run ? `${plural(overview.data.kpis.last_run.transfers, 'virement exécuté', 'virements exécutés')}, ${moneyText(overview.data.kpis.last_run.total)}` : 'Aucun lot exécuté'}
          />
        </KpiGrid>
      ) : null}
      {overview.isError && !preview.isError ? (
        <Alert tone="warning" title="Détail du mois indisponible">{`${overview.error?.message ?? 'La vue du mois n’a pas pu être chargée.'} La liste se limite aux montants reversables.`}</Alert>
      ) : null}
      {preview.data?.truncated ? <Alert tone="info" title="Aperçu limité">{`Seuls les ${String(preview.data.limit)} comptes les plus élevés sont affichés.`}</Alert> : null}

      <ListCard aria-label="Liste des reversements">
        <ListTabs
          label="Vues des reversements"
          value={filters.tab}
          onValueChange={(value) => { patch({ tab: PAYOUT_TABS.find((item) => item === value) ?? 'to_pay' }); }}
          tabs={[
            { value: 'to_pay', label: 'À reverser', count: ready ? activeCount('to_pay') : undefined },
            { value: 'history', label: 'Reversés', count: overview.data?.counts.paid },
            { value: 'blocked', label: 'Bloqués', count: ready ? activeCount('blocked') : undefined },
          ]}
          end={<SavedViews screen="reversements" filters={filters} onApply={(saved) => { setFilters(readPayoutFilters(saved)); }} />}
        >
          {filters.tab === 'history' ? (
            <PayoutHistoryTab mandantId={filters.mandant} onClearMandant={() => { patch({ mandant: '' }); }} />
          ) : (
            <>
              <FilterBar end={<ColumnsMenu columns={PAYOUT_COLUMNS} visible={columns} onChange={setColumns} />}>
                <ListSearch
                  label="Rechercher un reversement"
                  placeholder="Mandant, compte, référence…"
                  value={filters.q}
                  onChange={(q) => { patch({ q }); }}
                  fields={SEARCH_FIELDS}
                  field={filters.field}
                  onFieldChange={(field) => { patch({ field: readPayoutFilters({ field }).field }); }}
                />
                {groups.map((group) => (
                  <FilterButton key={group.id} label={group.label} {...(group.value === '' ? {} : { value: labelOf(group), onClear: () => { group.set(''); } })}>
                    <FilterOptions label={group.label} options={group.options} selected={group.value === '' ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ''); }} single />
                  </FilterButton>
                ))}
              </FilterBar>
              <FilterTokens
                tokens={groups.filter((group) => group.value !== '').map((group) => ({ id: group.id, label: group.label, value: group.id === 'month' ? monthLabel(group.value) : labelOf(group), onRemove: () => { group.set(''); } }))}
                onClearAll={() => { patch({ month: '', state: '', mandant: '', amount: '', reversible: '' }); }}
              />
              <SelectionBar count={chosen === null ? 0 : picked.length} summary={toPay ? `Total à reverser : ${moneyText(toPay)}` : undefined} onClear={() => { setChosen(new Set()); }} />
              {loadError ? <div className="p-4"><LoadError title={loadError.message} /></div> : null}
              {!ready && !loadError ? <div className="p-4"><ListLoading label="Chargement de l’aperçu des reversements" /></div> : null}
              {ready && lines.length === 0 ? (
                <div className="p-4"><EmptyState icon={Landmark} title="Aucun mandant à reverser" description="Aucun compte mandant n’a de solde payable pour le moment." /></div>
              ) : null}
              {ready && lines.length > 0 && shown.length === 0 ? (
                <div className="p-4"><EmptyState icon={Landmark} title={tab === 'blocked' ? 'Aucun mandant bloqué' : 'Aucun mandant ne correspond'} description="Modifiez la recherche, un filtre ou l’onglet." /></div>
              ) : null}
              {shown.length > 0 ? (
                <PayoutLinesTable
                  label="Net à reverser par mandant"
                  lines={rows}
                  totalLines={shown}
                  visible={columns}
                  selection={permissions.prepare ? { state: selectionState, isSelected: (id) => selected.has(id), toggle, toggleAll } : undefined}
                  onHold={permissions.prepare ? (line) => { if (line.account) setHoldTarget({ mandantId: line.id, name: line.name, currency: line.account.netPayable.currency }); } : undefined}
                />
              ) : null}
              <ListFooter
                summary={`Affichage de ${String(rows.length === 0 ? 0 : (current - 1) * size + 1)} à ${String((current - 1) * size + rows.length)} sur ${String(shown.length)}`}
                page={current}
                pageSize={size}
                onPageSizeChange={(next) => { setSize(next); setPage(1); }}
                hasPrevious={current > 1}
                hasNext={current * size < shown.length}
                onPrevious={() => { setPage(current - 1); }}
                onNext={() => { setPage(current + 1); }}
              />
            </>
          )}
        </ListTabs>
      </ListCard>

      <BatchesCard />
      <HoldsCard />
      <PlaceHoldDialog target={holdTarget} onClose={() => { setHoldTarget(null); }} />
      {!permissions.prepare ? <RoleNotice>Votre rôle permet la lecture seule des reversements.</RoleNotice> : null}
    </>
  );
}

function UnpaidAlert({ unpaid }: { unpaid: PayoutsOverview['unpaid'] }) {
  const { Link } = useGestionNavigation();
  const others = unpaid.unit_count - unpaid.units.length;
  const references = `${unpaid.units.map((unit) => unit.reference).join(', ')}${others > 0 ? ` et ${plural(others, 'autre lot', 'autres lots')}` : ''}`;
  return (
    <Alert tone="info" title={plural(unpaid.installments, 'loyer impayé n’est pas dans ce lot', 'loyers impayés ne sont pas dans ce lot')}>
      {`${references} : ${moneyText(unpaid.amount)}. Ils seront reversés après encaissement, avec les honoraires correspondants. `}
      <Link href={links.arrears} className="text-action-on-subtle underline underline-offset-2">Voir les impayés</Link>
    </Alert>
  );
}
