'use client';

import { ColumnsMenu, FilterBar, FilterButton, FilterOptions, FilterTokens, ListSearch, TextField } from '@eguardimmo/ui';
import type { ColumnOption, FilterToken } from '@eguardimmo/ui';
import { Building2, Clock, Euro, ListChecks, Send, UserRound } from 'lucide-react';
import { clearedFilters, parseDays } from './debtFilters';
import type { DebtFilterState } from './debtFilters';
import { AGE_RANGES } from './DebtKpis';
import { bucketLabel, nextStepLabel, plural } from './debtLabels';
import { DEBT_BUCKETS, LAST_REMINDERS, NEXT_STEPS, SEARCH_FIELDS } from './debtModel';
import type { DebtPage, LastReminder, SearchField } from './debtModel';
import { moneyText } from '../rent/labels';
import { parseAmount } from '../../../format/money';
import type { Currency } from '../../../format/money';

const fieldLabel: Record<SearchField, string> = { all: 'Tout', tenant: 'Locataire', property: 'Bien', mandant: 'Mandant' };
const reminderLabel: Record<LastReminder, string> = { never: 'Jamais relancé', within_7: '7 jours ou moins', over_7: 'Plus de 7 jours', over_30: 'Plus de 30 jours' };

export const DEBT_COLUMNS: readonly ColumnOption[] = [
  { value: 'tenant', label: 'Locataire', locked: true },
  { value: 'unit', label: 'Logement' },
  { value: 'mandant', label: 'Mandant' },
  { value: 'due', label: 'Échéance' },
  { value: 'outstanding', label: 'Reste dû' },
  { value: 'late', label: 'Retard' },
  { value: 'reminder', label: 'Dernière relance' },
  { value: 'next', label: 'Prochaine étape' },
];

const ageText = (min: string, max: string): string => {
  if (min !== '' && max !== '') return `${min} à ${max} j`;
  return min !== '' ? `${min} j et plus` : `${max} j au plus`;
};

const amountText = (filters: DebtFilterState): string => {
  if (filters.amountMin !== '' && filters.amountMax !== '') return `${filters.amountMin} à ${filters.amountMax}`;
  return filters.amountMin !== '' ? `dès ${filters.amountMin}` : `jusqu’à ${filters.amountMax}`;
};

export function DebtsFilterBar({
  filters,
  page,
  currency,
  columns,
  onColumns,
  onChange,
}: {
  filters: DebtFilterState;
  page: DebtPage | undefined;
  currency: Currency;
  columns: readonly string[];
  onColumns: (visible: string[]) => void;
  onChange: (next: DebtFilterState) => void;
}) {
  const set = (patch: Partial<DebtFilterState>) => { onChange({ ...filters, ...patch }); };
  const properties = page?.choices.properties ?? [];
  const mandants = page?.choices.mandants ?? [];
  const propertyName = properties.find((property) => property.id === filters.property)?.name ?? 'immeuble';
  const mandantName = mandants.find((mandant) => mandant.partyId === filters.mandant)?.name ?? 'mandant';
  const hasAge = filters.ageMin !== '' || filters.ageMax !== '';
  const hasAmount = filters.amountMin !== '' || filters.amountMax !== '';
  const amountError = (text: string) => (text.trim() !== '' && parseAmount(text, currency) === null ? 'Saisissez un montant, ex. 500 ou 450,50' : undefined);
  const daysError = (text: string) => (text.trim() !== '' && parseDays(text) === undefined ? 'Saisissez un nombre de jours' : undefined);

  const tokens: FilterToken[] = [];
  if (hasAge) tokens.push({ id: 'age', label: 'Ancienneté', value: ageText(filters.ageMin, filters.ageMax), onRemove: () => { set({ ageMin: '', ageMax: '' }); } });
  if (hasAmount) tokens.push({ id: 'amount', label: 'Montant dû', value: amountText(filters), onRemove: () => { set({ amountMin: '', amountMax: '' }); } });
  if (filters.property !== null) tokens.push({ id: 'property', label: 'Bien', value: propertyName, onRemove: () => { set({ property: null }); } });
  if (filters.mandant !== null) tokens.push({ id: 'mandant', label: 'Mandant', value: mandantName, onRemove: () => { set({ mandant: null }); } });
  if (filters.lastReminder !== null) tokens.push({ id: 'reminder', label: 'Dernière relance', value: reminderLabel[filters.lastReminder], onRemove: () => { set({ lastReminder: null }); } });
  if (filters.nextStep !== null) tokens.push({ id: 'next', label: 'Prochaine étape', value: nextStepLabel[filters.nextStep], onRemove: () => { set({ nextStep: null }); } });

  return (
    <>
      <FilterBar
        summary={page ? `${plural(page.total, 'dossier', 'dossiers')} · ${moneyText(page.totalOutstanding)}` : undefined}
        end={<ColumnsMenu columns={DEBT_COLUMNS} visible={columns} onChange={onColumns} />}
      >
        <ListSearch
          label="Rechercher une dette"
          placeholder="Locataire, bien, mandant…"
          value={filters.term}
          onChange={(term) => { set({ term }); }}
          fields={SEARCH_FIELDS.map((value) => ({ value, label: fieldLabel[value] }))}
          field={filters.field}
          onFieldChange={(field) => { set({ field: SEARCH_FIELDS.find((candidate) => candidate === field) ?? 'all' }); }}
        />
        <FilterButton label="Ancienneté" icon={Clock} value={hasAge ? ageText(filters.ageMin, filters.ageMax) : undefined} onClear={() => { set({ ageMin: '', ageMax: '' }); }}>
          <FilterOptions
            label="Tranche"
            single
            options={DEBT_BUCKETS.map((value) => ({ value, label: bucketLabel[value] }))}
            selected={DEBT_BUCKETS.filter((bucket) => AGE_RANGES[bucket].ageMin === filters.ageMin && AGE_RANGES[bucket].ageMax === filters.ageMax)}
            onChange={(selected) => {
              const bucket = DEBT_BUCKETS.find((candidate) => candidate === selected[0]);
              set(bucket ? AGE_RANGES[bucket] : { ageMin: '', ageMax: '' });
            }}
          />
          <TextField label="Jours de retard, au moins" placeholder="Ex. 10" inputMode="numeric" value={filters.ageMin} error={daysError(filters.ageMin)} onChange={(event) => { set({ ageMin: event.target.value }); }} />
          <TextField label="Jours de retard, au plus" placeholder="Ex. 60" inputMode="numeric" value={filters.ageMax} error={daysError(filters.ageMax)} onChange={(event) => { set({ ageMax: event.target.value }); }} />
        </FilterButton>
        <FilterButton label="Montant dû" icon={Euro} value={hasAmount ? amountText(filters) : undefined} onClear={() => { set({ amountMin: '', amountMax: '' }); }}>
          <TextField label="Montant minimum" placeholder="Ex. 500" inputMode="decimal" value={filters.amountMin} error={amountError(filters.amountMin)} onChange={(event) => { set({ amountMin: event.target.value }); }} />
          <TextField label="Montant maximum" placeholder="Ex. 2000" inputMode="decimal" value={filters.amountMax} error={amountError(filters.amountMax)} onChange={(event) => { set({ amountMax: event.target.value }); }} />
        </FilterButton>
        <FilterButton label="Bien ou adresse" icon={Building2} value={filters.property === null ? undefined : propertyName} onClear={() => { set({ property: null }); }}>
          {properties.length === 0 ? (
            <p className="text-body text-fg-subtle">Aucun bien concerné par une dette.</p>
          ) : (
            <FilterOptions label="Immeuble" single options={properties.map((property) => ({ value: property.id, label: property.name }))} selected={filters.property === null ? [] : [filters.property]} onChange={(selected) => { set({ property: selected[0] ?? null }); }} />
          )}
        </FilterButton>
        <FilterButton label="Mandant" icon={UserRound} value={filters.mandant === null ? undefined : mandantName} onClear={() => { set({ mandant: null }); }}>
          {mandants.length === 0 ? (
            <p className="text-body text-fg-subtle">Aucun mandant concerné par une dette.</p>
          ) : (
            <FilterOptions label="Mandant" single options={mandants.map((mandant) => ({ value: mandant.partyId, label: mandant.name ?? 'Mandant inconnu' }))} selected={filters.mandant === null ? [] : [filters.mandant]} onChange={(selected) => { set({ mandant: selected[0] ?? null }); }} />
          )}
        </FilterButton>
        <FilterButton label="Dernière relance" icon={Send} value={filters.lastReminder === null ? undefined : reminderLabel[filters.lastReminder]} onClear={() => { set({ lastReminder: null }); }}>
          <FilterOptions
            label="Dernière relance"
            single
            options={LAST_REMINDERS.map((value) => ({ value, label: reminderLabel[value] }))}
            selected={filters.lastReminder === null ? [] : [filters.lastReminder]}
            onChange={(selected) => { set({ lastReminder: LAST_REMINDERS.find((candidate) => candidate === selected[0]) ?? null }); }}
          />
        </FilterButton>
        <FilterButton label="Prochaine étape" icon={ListChecks} value={filters.nextStep === null ? undefined : nextStepLabel[filters.nextStep]} onClear={() => { set({ nextStep: null }); }}>
          <FilterOptions
            label="Prochaine étape"
            single
            options={NEXT_STEPS.map((value) => ({ value, label: nextStepLabel[value] }))}
            selected={filters.nextStep === null ? [] : [filters.nextStep]}
            onChange={(selected) => { set({ nextStep: NEXT_STEPS.find((candidate) => candidate === selected[0]) ?? null }); }}
          />
        </FilterButton>
      </FilterBar>
      <FilterTokens tokens={tokens} onClearAll={() => { onChange(clearedFilters({ ...filters, term: '' })); }} />
    </>
  );
}
