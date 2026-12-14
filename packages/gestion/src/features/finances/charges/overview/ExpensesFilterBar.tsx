'use client';

import { ColumnsMenu, FilterBar, FilterButton, FilterOptions, FilterTokens, ListSearch, TextField } from '@eguardimmo/ui';
import type { ColumnOption, FilterToken } from '@eguardimmo/ui';
import { Building2, CalendarDays, SlidersHorizontal, Tag, Truck, UserRound } from 'lucide-react';
import { ChoiceFilter } from '../../overview/ChoiceFilter';
import { countText } from '../../overview/pages';
import { formatDateFr } from '../../../locataires/kit/dates';
import { settlementLabel } from '../labels';
import { EXPENSE_SETTLEMENTS } from '../model';
import { DEFAULT_EXPENSE_FILTERS, EXPENSE_FIELDS, invertedRange } from './expenseFilters';
import type { ExpenseFilterState } from './expenseFilters';
import type { ExpenseOverview } from './schemas';

const fieldLabel: Record<(typeof EXPENSE_FIELDS)[number], string> = { all: 'Tout', supplier: 'Fournisseur', property: 'Bien', category: 'Catégorie' };

export const EXPENSE_COLUMNS: readonly ColumnOption[] = [
  { value: 'date', label: 'Date' },
  { value: 'supplier', label: 'Fournisseur', locked: true },
  { value: 'property', label: 'Bien et mandant' },
  { value: 'category', label: 'Catégorie' },
  { value: 'amount', label: 'Montant TTC' },
  { value: 'recoverable', label: 'Refacturable' },
  { value: 'settlement', label: 'Règlement' },
  { value: 'state', label: 'État' },
];

export const DEFAULT_EXPENSE_COLUMNS = EXPENSE_COLUMNS.map((column) => column.value).filter((value) => value !== 'settlement');

const periodText = (from: string, to: string): string => {
  if (from !== '' && to !== '') return `${formatDateFr(from)} au ${formatDateFr(to)}`;
  return from !== '' ? `dès le ${formatDateFr(from)}` : `jusqu’au ${formatDateFr(to)}`;
};

export function ExpensesFilterBar({ filters, data, columns, onColumns, onChange }: {
  filters: ExpenseFilterState;
  data: ExpenseOverview;
  columns: readonly string[];
  onColumns: (visible: string[]) => void;
  onChange: (next: ExpenseFilterState) => void;
}) {
  const set = (patch: Partial<ExpenseFilterState>) => { onChange({ ...filters, ...patch }); };
  const { categories, properties, mandants, suppliers } = data.meta.choices;
  const hasPeriod = filters.from !== '' || filters.to !== '';
  const settlement = filters.settlement === '' ? undefined : settlementLabel[filters.settlement];
  const labelOf = (choices: readonly { id: string; label: string }[], id: string, fallback: string) => choices.find((choice) => choice.id === id)?.label ?? fallback;

  const tokens: FilterToken[] = [];
  if (hasPeriod) tokens.push({ id: 'period', label: 'Période', value: periodText(filters.from, filters.to), onRemove: () => { set({ from: '', to: '' }); } });
  if (filters.category !== '') tokens.push({ id: 'category', label: 'Catégorie', value: labelOf(categories, filters.category, 'Catégorie'), onRemove: () => { set({ category: '' }); } });
  if (filters.property !== '') tokens.push({ id: 'property', label: 'Bien', value: labelOf(properties, filters.property, 'Bien'), onRemove: () => { set({ property: '' }); } });
  if (filters.mandant !== '') tokens.push({ id: 'mandant', label: 'Mandant', value: labelOf(mandants, filters.mandant, 'Mandant'), onRemove: () => { set({ mandant: '' }); } });
  if (filters.supplier !== '') tokens.push({ id: 'supplier', label: 'Fournisseur', value: labelOf(suppliers, filters.supplier, 'Fournisseur'), onRemove: () => { set({ supplier: '' }); } });
  if (settlement !== undefined) tokens.push({ id: 'settlement', label: 'Règlement', value: settlement, onRemove: () => { set({ settlement: '' }); } });

  return (
    <>
      <FilterBar
        summary={countText(data.meta.total, 'résultat', 'résultats')}
        end={<ColumnsMenu columns={EXPENSE_COLUMNS} visible={columns} onChange={onColumns} />}
      >
        <ListSearch
          label="Rechercher une dépense"
          placeholder="Fournisseur, bien, catégorie…"
          value={filters.q}
          onChange={(q) => { set({ q }); }}
          fields={EXPENSE_FIELDS.map((value) => ({ value, label: fieldLabel[value] }))}
          field={filters.in}
          onFieldChange={(field) => { set({ in: EXPENSE_FIELDS.find((candidate) => candidate === field) ?? 'all' }); }}
        />
        <FilterButton label="Période" icon={CalendarDays} value={hasPeriod ? periodText(filters.from, filters.to) : undefined} onClear={() => { set({ from: '', to: '' }); }}>
          <TextField label="Pièce à partir du" type="date" placeholder="AAAA-MM-JJ" value={filters.from} onChange={(event) => { set({ from: event.target.value }); }} />
          <TextField label="Pièce jusqu’au (inclus)" type="date" placeholder="AAAA-MM-JJ" value={filters.to} error={invertedRange(filters) ? 'La date de fin précède la date de début.' : undefined} onChange={(event) => { set({ to: event.target.value }); }} />
        </FilterButton>
        <ChoiceFilter label="Catégorie" icon={Tag} choices={categories} value={filters.category} empty="Aucune catégorie utilisée." onChange={(category) => { set({ category }); }} />
        <ChoiceFilter label="Bien ou adresse" icon={Building2} choices={properties} value={filters.property} empty="Aucun bien concerné." onChange={(property) => { set({ property }); }} />
        <ChoiceFilter label="Mandant" icon={UserRound} choices={mandants} value={filters.mandant} empty="Aucun mandant concerné." onChange={(mandant) => { set({ mandant }); }} />
        <ChoiceFilter label="Fournisseur" icon={Truck} choices={suppliers} value={filters.supplier} empty="Aucun fournisseur identifié." onChange={(supplier) => { set({ supplier }); }} />
        <FilterButton label="Plus de filtres" icon={SlidersHorizontal} count={settlement === undefined ? 0 : 1} onClear={() => { set({ settlement: '' }); }}>
          <FilterOptions
            label="Règlement"
            single
            options={EXPENSE_SETTLEMENTS.map((value) => ({ value, label: settlementLabel[value] }))}
            selected={filters.settlement === '' ? [] : [filters.settlement]}
            onChange={(selected) => { set({ settlement: EXPENSE_SETTLEMENTS.find((candidate) => candidate === selected[0]) ?? '' }); }}
          />
        </FilterButton>
      </FilterBar>
      <FilterTokens tokens={tokens} onClearAll={() => { onChange({ ...DEFAULT_EXPENSE_FILTERS, tab: filters.tab, sort: filters.sort, direction: filters.direction }); }} />
    </>
  );
}
