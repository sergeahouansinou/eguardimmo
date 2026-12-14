'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Alert, ColumnsMenu, EmptyState, EntityCell, FilterBar, FilterButton, FilterOptions, FilterTokens, IconButton, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, Menu, MenuContent, MenuItem, MenuTrigger, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, TextField } from '@eguardimmo/ui';
import { Eye, Landmark, MoreHorizontal } from 'lucide-react';
import { useState } from 'react';
import { z } from 'zod';
import { plural } from '../labels';
import { ownerFundsPaths } from '../paths';
import { sumMoney } from '../totals';
import type { Money } from '../model';
import { ListLoading, useGestionNavigation } from '../../../locataires/kit';
import { formatDateFr, todayIso } from '../../../locataires/kit/dates';
import { dashMoney, initials, legalText, matches } from './format';
import { useTrustBalances } from './hooks';
import { ListExport } from './ListExport';
import type { ExportColumn } from './ListExport';
import type { TrustBalances } from './schemas';

const filtersSchema = z.object({
  group: z.enum(['mandant', 'lease']).catch('mandant'),
  q: z.string().max(100).catch(''),
  field: z.enum(['all', 'mandant', 'lease', 'tenant']).catch('all'),
  asOf: z.string().regex(/^(\d{4}-\d{2}-\d{2})?$/).catch(''),
  mandant: z.union([z.literal(''), z.guid()]).catch(''),
});

type Filters = z.infer<typeof filtersSchema>;
type MandantRow = Extract<TrustBalances, { group: 'mandant' }>['rows'][number];
type LeaseRow = Extract<TrustBalances, { group: 'lease' }>['rows'][number];
type Row = MandantRow | LeaseRow;

const isLease = (row: Row): row is LeaseRow => 'lease' in row;
const idOf = (row: Row): string => (isLease(row) ? row.lease.id : row.mandant.id);

const LEASE_FIELDS = [
  { value: 'all', label: 'Tout' },
  { value: 'mandant', label: 'Mandant' },
  { value: 'lease', label: 'Bail ou lot' },
  { value: 'tenant', label: 'Locataire' },
];

function searched(row: Row, field: Filters['field']): string[] {
  const mandant = [row.mandant.display_name];
  if (!isLease(row)) return mandant;
  const lease = [row.lease.reference, ...row.units.map((unit) => unit.reference)];
  const tenants = row.tenants.map((tenant) => tenant.display_name);
  return { all: [...mandant, ...lease, ...tenants], mandant, lease, tenant: tenants }[field];
}

const COLUMNS = [
  { value: 'payable', label: 'À reverser' },
  { value: 'deposits', label: 'Dépôts de garantie' },
  { value: 'advances', label: 'Avances' },
  { value: 'total', label: 'Total détenu' },
  { value: 'last', label: 'Dernier mouvement' },
];

const AMOUNT_EXPORT: ExportColumn<Row>[] = [
  { value: 'deposits', label: 'Dépôts de garantie', cell: (row) => dashMoney(row.deposits) },
  { value: 'advances', label: 'Avances', cell: (row) => dashMoney(row.advances) },
  { value: 'total', label: 'Total détenu', cell: (row) => dashMoney(row.total) },
  { value: 'last', label: 'Dernier mouvement', cell: (row) => formatDateFr(row.last_movement_on) },
];

const MANDANT_EXPORT: ExportColumn<Row>[] = [
  { value: 'mandant', label: 'Mandant', cell: (row) => row.mandant.display_name },
  { value: 'payable', label: 'À reverser', cell: (row) => (isLease(row) ? '' : dashMoney(row.payable)) },
  ...AMOUNT_EXPORT,
];

const LEASE_EXPORT: ExportColumn<Row>[] = [
  { value: 'lease', label: 'Bail', cell: (row) => (isLease(row) ? row.lease.reference : '') },
  { value: 'units', label: 'Lots', cell: (row) => (isLease(row) ? row.units.map((unit) => unit.reference).join(', ') : '') },
  { value: 'tenants', label: 'Locataires', cell: (row) => (isLease(row) ? row.tenants.map((tenant) => tenant.display_name).join(', ') : '') },
  { value: 'mandant', label: 'Mandant', cell: (row) => row.mandant.display_name },
  ...AMOUNT_EXPORT,
];

export function useTrustList() {
  const [filters, setFilters] = useState<Filters>(() => filtersSchema.parse({}));
  const [page, setPage] = useState(1);
  const [size, setSize] = useState(25);
  const [visibleColumns, setVisibleColumns] = useState(() => COLUMNS.map((column) => column.value));
  const asOf = filters.asOf === '' ? todayIso() : filters.asOf;
  const balances = useTrustBalances(asOf, filters.group);
  const rows: readonly Row[] = balances.data?.rows ?? [];
  const shown = rows.filter((row) => (filters.mandant === '' || row.mandant.id === filters.mandant) && matches(filters.q, ...searched(row, filters.field)));
  const patch = (changes: Partial<Filters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
  };
  return { filters, patch, setFilters: (saved: unknown) => { setFilters(filtersSchema.parse(saved)); setPage(1); }, page, setPage, size, setSize, visibleColumns, setVisibleColumns, asOf, balances, rows, shown };
}

export type TrustList = ReturnType<typeof useTrustList>;

export function TrustExport({ list }: { list: TrustList }) {
  return (
    <ListExport
      title="Exporter l’état des fonds"
      label="Exporter l’état des fonds"
      filename={`fonds-de-tiers-${list.asOf}.csv`}
      rows={list.shown}
      columns={list.filters.group === 'lease' ? LEASE_EXPORT : MANDANT_EXPORT}
      idOf={idOf}
    />
  );
}

export function TrustKpis({ kpis }: { kpis: TrustBalances['kpis'] }) {
  const { deposits, guarantee, bank } = kpis;
  return (
    <KpiGrid>
      <KpiCard label="Fonds détenus" value={dashMoney(kpis.held)} detail="Dus aux mandants et aux locataires" />
      <KpiCard label="Dont dépôts de garantie" value={dashMoney(deposits.amount)} detail={plural(deposits.lease_count, 'bail', 'baux')} />
      <KpiCard
        label="Garantie financière"
        value={dashMoney(guarantee?.amount)}
        detail={guarantee ? `${(guarantee.used_basis_points / 100).toLocaleString('fr-FR', { maximumFractionDigits: 0 })} % utilisés` : 'Non renseignée'}
      />
      <KpiCard
        label="Écart avec la banque"
        value={dashMoney(bank?.difference)}
        detail={bank?.reconciled_on ? `Rapprochement du ${formatDateFr(bank.reconciled_on)}` : 'Aucun rapprochement'}
      />
    </KpiGrid>
  );
}

export function TrustBalancesList({ list }: { list: TrustList }) {
  const { filters, patch, balances, rows, shown, page, size } = list;
  const pageCount = Math.max(1, Math.ceil(shown.length / size));
  const current = Math.min(page, pageCount);
  const visible = shown.slice((current - 1) * size, current * size);
  const mandants = [...new Map(rows.map((row) => [row.mandant.id, row.mandant.display_name]))].map(([value, label]) => ({ value, label }));
  const mandantName = mandants.find((option) => option.value === filters.mandant)?.label ?? filters.mandant;
  const tokens = [
    ...(filters.asOf === '' ? [] : [{ id: 'asOf', label: 'Date', value: formatDateFr(filters.asOf), onRemove: () => { patch({ asOf: '' }); } }]),
    ...(filters.mandant === '' ? [] : [{ id: 'mandant', label: 'Mandant', value: mandantName, onRemove: () => { patch({ mandant: '' }); } }]),
  ];

  return (
    <ListCard aria-label="Fonds détenus par compte">
      <ListTabs
        label="Regroupement des fonds"
        value={filters.group}
        onValueChange={(value) => { patch({ group: value === 'lease' ? 'lease' : 'mandant' }); }}
        tabs={[
          { value: 'mandant', label: 'Par mandant', count: balances.data?.counts.mandants },
          { value: 'lease', label: 'Par bail', count: balances.data?.counts.leases },
        ]}
        end={<SavedViews screen="fonds" filters={filters} onApply={list.setFilters} />}
      >
        <FilterBar
          summary={balances.data ? plural(shown.length, 'résultat', 'résultats') : undefined}
          end={<ColumnsMenu columns={filters.group === 'lease' ? COLUMNS.filter((column) => column.value !== 'payable') : COLUMNS} visible={list.visibleColumns} onChange={list.setVisibleColumns} />}
        >
          <ListSearch
            label="Rechercher un compte"
            placeholder={filters.group === 'lease' ? 'Bail, lot, locataire…' : 'Mandant…'}
            value={filters.q}
            onChange={(q) => { patch({ q }); }}
            {...(filters.group === 'lease'
              ? { fields: LEASE_FIELDS, field: filters.field, onFieldChange: (field: string) => { patch({ field: filtersSchema.shape.field.parse(field) }); } }
              : {})}
          />
          <FilterButton label="Date" value={formatDateFr(list.asOf)} {...(filters.asOf === '' ? {} : { onClear: () => { patch({ asOf: '' }); } })}>
            <TextField label="Situation au" type="date" placeholder="AAAA-MM-JJ" max={todayIso()} value={list.asOf} onChange={(event) => { patch({ asOf: event.target.value }); }} />
          </FilterButton>
          <FilterButton label="Mandant" {...(filters.mandant === '' ? {} : { value: mandantName, onClear: () => { patch({ mandant: '' }); } })}>
            <FilterOptions label="Mandant" options={mandants} selected={filters.mandant === '' ? [] : [filters.mandant]} onChange={(next) => { patch({ mandant: next.at(-1) ?? '' }); }} single />
          </FilterButton>
        </FilterBar>
        <FilterTokens tokens={tokens} onClearAll={() => { patch({ asOf: '', mandant: '' }); }} />
        {balances.isError ? <div className="p-4"><Alert tone="warning" title="État des fonds indisponible">{balances.error?.message ?? 'L’état des fonds n’a pas pu être chargé.'}</Alert></div> : null}
        {!balances.data && !balances.isError ? <div className="p-4"><ListLoading label="Chargement de l’état des fonds" /></div> : null}
        {balances.data && shown.length === 0 ? <div className="p-4"><EmptyState icon={Landmark} title="Aucun fonds détenu" description="Aucun compte ne correspond à ces critères." /></div> : null}
        {visible.length > 0 ? <BalancesTable lease={filters.group === 'lease'} rows={visible} all={shown} columns={list.visibleColumns} /> : null}
        <ListFooter
          summary={`Affichage de ${String(visible.length === 0 ? 0 : (current - 1) * size + 1)} à ${String((current - 1) * size + visible.length)} sur ${String(shown.length)}`}
          page={current}
          pageSize={size}
          onPageSizeChange={(next) => { list.setSize(next); list.setPage(1); }}
          hasPrevious={current > 1}
          hasNext={current < pageCount}
          onPrevious={() => { list.setPage(current - 1); }}
          onNext={() => { list.setPage(current + 1); }}
        />
      </ListTabs>
    </ListCard>
  );
}

const sum = (values: readonly Money[]): string => dashMoney(sumMoney(values));

function BalancesTable({ lease, rows, all, columns }: { lease: boolean; rows: readonly Row[]; all: readonly Row[]; columns: readonly string[] }) {
  const { Link } = useGestionNavigation();
  const has = (column: string) => columns.includes(column);
  return (
    <Table density="list" aria-label={lease ? 'Fonds détenus par bail' : 'Fonds détenus par mandant'}>
      <TableHead>
        <TableRow>
          <TableHeaderCell>{lease ? 'Bail' : 'Mandant'}</TableHeaderCell>
          {lease ? <TableHeaderCell>Mandant</TableHeaderCell> : null}
          {!lease && has('payable') ? <TableHeaderCell numeric>À reverser</TableHeaderCell> : null}
          {has('deposits') ? <TableHeaderCell numeric>Dépôts de garantie</TableHeaderCell> : null}
          {has('advances') ? <TableHeaderCell numeric>Avances</TableHeaderCell> : null}
          {has('total') ? <TableHeaderCell numeric>Total détenu</TableHeaderCell> : null}
          {has('last') ? <TableHeaderCell>Dernier mouvement</TableHeaderCell> : null}
          {lease ? null : <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>}
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => (
          <TableRow key={idOf(row)}>
            <TableCell>
              {isLease(row) ? (
                <EntityCell title={row.lease.reference} subtitle={[...row.units.map((unit) => unit.reference), ...row.tenants.map((tenant) => tenant.display_name)].join(' · ')} />
              ) : (
                <EntityCell
                  media={<span aria-hidden="true" className="inline-flex size-8 shrink-0 items-center justify-center rounded-full bg-muted text-caption font-semibold text-fg-muted">{initials(row.mandant.display_name)}</span>}
                  title={<Link href={ownerFundsPaths.mandant(row.mandant.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{row.mandant.display_name}</Link>}
                  subtitle={legalText(row.mandant)}
                />
              )}
            </TableCell>
            {isLease(row) ? <TableCell>{row.mandant.display_name}</TableCell> : null}
            {!isLease(row) && has('payable') ? <TableCell numeric>{dashMoney(row.payable)}</TableCell> : null}
            {has('deposits') ? <TableCell numeric>{dashMoney(row.deposits)}</TableCell> : null}
            {has('advances') ? <TableCell numeric>{dashMoney(row.advances)}</TableCell> : null}
            {has('total') ? <TableCell numeric strong>{dashMoney(row.total)}</TableCell> : null}
            {has('last') ? <TableCell>{formatDateFr(row.last_movement_on)}</TableCell> : null}
            {isLease(row) ? null : (
              <TableCell>
                <Menu>
                  <MenuTrigger asChild>
                    <IconButton label={`Plus d’actions pour ${row.mandant.display_name}`} icon={MoreHorizontal} />
                  </MenuTrigger>
                  <MenuContent>
                    <MenuItem icon={Eye} href={ownerFundsPaths.mandant(row.mandant.id)}>Voir le compte</MenuItem>
                  </MenuContent>
                </Menu>
              </TableCell>
            )}
          </TableRow>
        ))}
        <TableRow total>
          <TableCell strong>Total</TableCell>
          {lease ? <TableCell /> : null}
          {!lease && has('payable') ? <TableCell numeric>{sum(all.flatMap((row) => (isLease(row) ? [] : [row.payable])))}</TableCell> : null}
          {has('deposits') ? <TableCell numeric>{sum(all.map((row) => row.deposits))}</TableCell> : null}
          {has('advances') ? <TableCell numeric>{sum(all.map((row) => row.advances))}</TableCell> : null}
          {has('total') ? <TableCell numeric>{sum(all.map((row) => row.total))}</TableCell> : null}
          {has('last') ? <TableCell /> : null}
          {lease ? null : <TableCell />}
        </TableRow>
      </TableBody>
    </Table>
  );
}
