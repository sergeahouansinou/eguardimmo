'use client';

import { Checkbox, ColumnsMenu, DateRangeField, FilterBar, FilterButton, FilterOptions, ListSearch } from '@eguardimmo/ui';
import type { SelectOption } from '@eguardimmo/ui';
import { Building2, CalendarDays, CircleDot, Flag, HardHat, SlidersHorizontal } from 'lucide-react';
import { formatDateFr } from '../../locataires/kit/dates';
import { originLabel, priorityBadge, statusBadge } from '../labels';
import { INTERVENTION_SEARCH_FIELDS, INTERVENTION_STATUSES, ORIGINS, PRIORITIES } from '../model';
import type { InterventionSearchField } from '../model';
import { isDueRangeInvalid } from './interventionsCriteria';
import type { InterventionCriteria } from './interventionsCriteria';
import { INTERVENTION_COLUMNS } from './InterventionsTable';

const SEARCH_LABELS: Record<InterventionSearchField, string> = { all: 'Tout', subject: 'Sujet', property: 'Bien', supplier: 'Intervenant' };
const PRIORITY_OPTIONS = PRIORITIES.map((value) => ({ value, label: priorityBadge[value].label }));
const STATUS_OPTIONS = INTERVENTION_STATUSES.map((value) => ({ value, label: statusBadge[value].label }));
const ORIGIN_OPTIONS = ORIGINS.map((value) => ({ value, label: originLabel[value] }));

const labelOf = (options: readonly { value: string; label: string }[], value: string): string | undefined => options.find((option) => option.value === value)?.label;

export interface InterventionsFilterBarProps {
  criteria: InterventionCriteria;
  onChange: (patch: Partial<InterventionCriteria>) => void;
  total: number | undefined;
  propertyOptions: readonly SelectOption[];
  supplierOptions: readonly SelectOption[];
  columns: readonly string[];
  onColumnsChange: (visible: string[]) => void;
}

export function InterventionsFilterBar({ criteria, onChange, total, propertyOptions, supplierOptions, columns, onColumnsChange }: InterventionsFilterBarProps) {
  const range = [criteria.dueFrom && `dès le ${formatDateFr(criteria.dueFrom)}`, criteria.dueTo && `jusqu’au ${formatDateFr(criteria.dueTo)}`].filter(Boolean).join(', ');
  const more = Number(criteria.origin !== '') + Number(criteria.overdue);
  return (
    <FilterBar
      summary={total === undefined ? undefined : `${String(total)} résultat${total > 1 ? 's' : ''}`}
      end={<ColumnsMenu columns={INTERVENTION_COLUMNS} visible={columns} onChange={onColumnsChange} />}
    >
      <ListSearch
        label="Rechercher une intervention"
        placeholder="Sujet, bien, intervenant…"
        value={criteria.q}
        onChange={(q) => { onChange({ q }); }}
        fields={INTERVENTION_SEARCH_FIELDS.map((value) => ({ value, label: SEARCH_LABELS[value] }))}
        field={criteria.searchIn}
        onFieldChange={(next) => { onChange({ searchIn: INTERVENTION_SEARCH_FIELDS.find((value) => value === next) ?? 'all' }); }}
      />
      <FilterButton label="Bien ou adresse" icon={Building2} value={labelOf(propertyOptions, criteria.propertyId)} onClear={() => { onChange({ propertyId: '' }); }}>
        <FilterOptions label="Bien" single options={propertyOptions} selected={criteria.propertyId ? [criteria.propertyId] : []} onChange={(selected) => { onChange({ propertyId: selected[0] ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Priorité" icon={Flag} value={labelOf(PRIORITY_OPTIONS, criteria.priority)} onClear={() => { onChange({ priority: '' }); }}>
        <FilterOptions label="Priorité" single options={PRIORITY_OPTIONS} selected={criteria.priority ? [criteria.priority] : []} onChange={(selected) => { onChange({ priority: PRIORITIES.find((value) => value === selected[0]) ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Échéance" icon={CalendarDays} value={range || undefined} onClear={() => { onChange({ dueFrom: '', dueTo: '' }); }}>
        <DateRangeField
          legend="Échéance"
          from={criteria.dueFrom}
          to={criteria.dueTo}
          onFromChange={(dueFrom) => { onChange({ dueFrom }); }}
          onToChange={(dueTo) => { onChange({ dueTo }); }}
          error={isDueRangeInvalid(criteria) ? 'La date de fin doit être postérieure ou égale au début.' : undefined}
          hint="Inclut les interventions dont un passage est prévu sur la période."
        />
      </FilterButton>
      <FilterButton label="Intervenant" icon={HardHat} value={labelOf(supplierOptions, criteria.supplierId)} onClear={() => { onChange({ supplierId: '' }); }}>
        <FilterOptions label="Intervenant" single options={supplierOptions} selected={criteria.supplierId ? [criteria.supplierId] : []} onChange={(selected) => { onChange({ supplierId: selected[0] ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Statut" icon={CircleDot} value={labelOf(STATUS_OPTIONS, criteria.status)} onClear={() => { onChange({ status: '' }); }}>
        <FilterOptions label="Statut" single options={STATUS_OPTIONS} selected={criteria.status ? [criteria.status] : []} onChange={(selected) => { onChange({ status: INTERVENTION_STATUSES.find((value) => value === selected[0]) ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Plus de filtres" icon={SlidersHorizontal} count={more} onClear={() => { onChange({ origin: '', overdue: false }); }}>
        <FilterOptions label="Origine" single options={ORIGIN_OPTIONS} selected={criteria.origin ? [criteria.origin] : []} onChange={(selected) => { onChange({ origin: ORIGINS.find((value) => value === selected[0]) ?? '' }); }} />
        <Checkbox label="En retard seulement" checked={criteria.overdue} onChange={(event) => { onChange({ overdue: event.target.checked }); }} />
      </FilterButton>
    </FilterBar>
  );
}
