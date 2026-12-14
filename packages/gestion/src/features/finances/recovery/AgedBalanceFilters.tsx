'use client';

import { ColumnsMenu, FilterBar, FilterButton, FilterOptions, FilterTokens, ListSearch, TextField } from '@eguardimmo/ui';
import type { ColumnOption, FilterToken } from '@eguardimmo/ui';
import { Banknote, CalendarDays, Clock, MapPin, SlidersHorizontal, UserRound } from 'lucide-react';
import { ALL, NO_FILTERS, NO_STEP, TRANCHES, trancheLabel } from './agedBalanceView';
import type { BalanceFilters, Choice } from './agedBalanceView';
import { nextStepLabel, plural } from './debtLabels';
import { NEXT_STEPS, SEARCH_FIELDS } from './debtModel';
import type { SearchField } from './debtModel';
import type { Money } from './model';
import { moneyText } from '../rent/labels';
import { formatDateFr, todayIso } from '../../locataires/kit/dates';

const fieldLabel: Record<SearchField, string> = { all: 'Tout', tenant: 'Locataire', property: 'Bien', mandant: 'Mandant' };

export const BALANCE_COLUMNS: readonly ColumnOption[] = [
  { value: 'tenant', label: 'Locataire', locked: true },
  { value: 'total', label: 'Dette totale' },
  { value: 'notDue', label: 'Non échu' },
  { value: '0_30', label: '0 à 30 j' },
  { value: '31_60', label: '31 à 60 j' },
  { value: '61_90', label: '61 à 90 j' },
  { value: 'over_90', label: 'Plus de 90 j' },
  { value: 'payment', label: 'Dernier paiement' },
  { value: 'followUp', label: 'Suivi' },
];

const STEP_CHOICES = [...NEXT_STEPS, NO_STEP] as const;

const stepLabel = (step: BalanceFilters['nextStep']): string => {
  if (step === ALL) return '';
  return step === NO_STEP ? 'Sans étape' : nextStepLabel[step];
};

export function AgedBalanceFilters({
  asOf,
  filters,
  minimumInvalid,
  mandants,
  properties,
  debtors,
  total,
  columns,
  onColumns,
  onChange,
}: {
  asOf: string;
  filters: BalanceFilters;
  minimumInvalid: boolean;
  mandants: readonly Choice[];
  properties: readonly Choice[];
  debtors: number;
  total: Money;
  columns: readonly string[];
  onColumns: (visible: string[]) => void;
  onChange: (next: BalanceFilters) => void;
}) {
  const set = (patch: Partial<BalanceFilters>) => { onChange({ ...filters, ...patch }); };
  const nameOf = (choices: readonly Choice[], value: string) => choices.find((choice) => choice.value === value)?.label ?? value;
  const extras = [filters.nextStep === ALL ? null : stepLabel(filters.nextStep), filters.noAccountOnly ? 'Sans espace locataire' : null].filter((part) => part !== null);

  const tokens: FilterToken[] = [];
  if (filters.tranche !== ALL) tokens.push({ id: 'tranche', label: 'Tranche', value: trancheLabel[filters.tranche], onRemove: () => { set({ tranche: ALL }); } });
  if (filters.mandantId !== ALL) tokens.push({ id: 'mandant', label: 'Mandant', value: nameOf(mandants, filters.mandantId), onRemove: () => { set({ mandantId: ALL }); } });
  if (filters.propertyId !== ALL) tokens.push({ id: 'property', label: 'Immeuble', value: nameOf(properties, filters.propertyId), onRemove: () => { set({ propertyId: ALL }); } });
  if (filters.minimumText.trim() !== '') tokens.push({ id: 'minimum', label: 'Montant minimum', value: filters.minimumText, onRemove: () => { set({ minimumText: '' }); } });
  if (filters.nextStep !== ALL) tokens.push({ id: 'step', label: 'Suivi', value: stepLabel(filters.nextStep), onRemove: () => { set({ nextStep: ALL }); } });
  if (filters.noAccountOnly) tokens.push({ id: 'account', label: 'Accès', value: 'Sans espace locataire', onRemove: () => { set({ noAccountOnly: false }); } });

  return (
    <div className="print:hidden">
      <FilterBar
        summary={`${plural(debtors, 'locataire', 'locataires')} · ${moneyText(total)}`}
        end={<ColumnsMenu columns={BALANCE_COLUMNS} visible={columns} onChange={onColumns} />}
      >
        <ListSearch
          label="Filtrer la balance"
          placeholder="Locataire, bien, mandant…"
          value={filters.term}
          onChange={(term) => { set({ term }); }}
          fields={SEARCH_FIELDS.map((value) => ({ value, label: fieldLabel[value] }))}
          field={filters.field}
          onFieldChange={(field) => { set({ field: SEARCH_FIELDS.find((candidate) => candidate === field) ?? 'all' }); }}
        />
        <FilterButton label="Date d’arrêté" icon={CalendarDays} value={formatDateFr(asOf)} onClear={filters.asOf === null ? undefined : () => { set({ asOf: null }); }}>
          <TextField
            label="Arrêter la balance au"
            placeholder="jj/mm/aaaa"
            type="date"
            min="2000-01-01"
            max={todayIso()}
            value={filters.asOf ?? asOf}
            onChange={(event) => {
              const next = event.target.value;
              if (next === '' || (next >= '2000-01-01' && next <= todayIso())) set({ asOf: next === '' || next === todayIso() ? null : next });
            }}
          />
        </FilterButton>
        <FilterButton label="Tranche" icon={Clock} value={filters.tranche === ALL ? undefined : trancheLabel[filters.tranche]} onClear={() => { set({ tranche: ALL }); }}>
          <FilterOptions
            label="Tranche"
            single
            options={TRANCHES.map((value) => ({ value, label: trancheLabel[value] }))}
            selected={filters.tranche === ALL ? [] : [filters.tranche]}
            onChange={(selected) => { set({ tranche: TRANCHES.find((candidate) => candidate === selected[0]) ?? ALL }); }}
          />
        </FilterButton>
        <FilterButton label="Mandant" icon={UserRound} value={filters.mandantId === ALL ? undefined : nameOf(mandants, filters.mandantId)} onClear={() => { set({ mandantId: ALL }); }}>
          <FilterOptions label="Mandant" single options={mandants} selected={filters.mandantId === ALL ? [] : [filters.mandantId]} onChange={(selected) => { set({ mandantId: selected[0] ?? ALL }); }} />
        </FilterButton>
        <FilterButton label="Immeuble ou adresse" icon={MapPin} value={filters.propertyId === ALL ? undefined : nameOf(properties, filters.propertyId)} onClear={() => { set({ propertyId: ALL }); }}>
          <FilterOptions label="Immeuble" single options={properties} selected={filters.propertyId === ALL ? [] : [filters.propertyId]} onChange={(selected) => { set({ propertyId: selected[0] ?? ALL }); }} />
        </FilterButton>
        <FilterButton label="Montant minimum" icon={Banknote} value={filters.minimumText.trim() || undefined} onClear={() => { set({ minimumText: '' }); }}>
          <TextField
            label="Dette totale au moins"
            placeholder="Ex. 500"
            inputMode="decimal"
            value={filters.minimumText}
            error={minimumInvalid ? 'Saisissez un montant, ex. 500 ou 450,50' : undefined}
            onChange={(event) => { set({ minimumText: event.target.value }); }}
          />
        </FilterButton>
        <FilterButton label="Plus de filtres" icon={SlidersHorizontal} value={extras.length > 0 ? extras.join(', ') : undefined} onClear={() => { set({ nextStep: NO_FILTERS.nextStep, noAccountOnly: false }); }}>
          <FilterOptions
            label="Suivi"
            single
            options={[...NEXT_STEPS.map((value) => ({ value, label: nextStepLabel[value] })), { value: NO_STEP, label: 'Sans étape' }]}
            selected={filters.nextStep === ALL ? [] : [filters.nextStep]}
            onChange={(selected) => { set({ nextStep: STEP_CHOICES.find((candidate) => candidate === selected[0]) ?? ALL }); }}
          />
          <FilterOptions label="Accès" options={[{ value: 'noAccount', label: 'Sans espace locataire' }]} selected={filters.noAccountOnly ? ['noAccount'] : []} onChange={(selected) => { set({ noAccountOnly: selected.length > 0 }); }} />
        </FilterButton>
      </FilterBar>
      <FilterTokens tokens={tokens} onClearAll={() => { onChange({ ...NO_FILTERS, asOf: filters.asOf, sort: filters.sort, direction: filters.direction }); }} />
    </div>
  );
}
