'use client';

import { Checkbox, ColumnsMenu, DateRangeField, FilterBar, FilterButton, FilterOptions, ListSearch } from '@eguardimmo/ui';
import type { SelectOption } from '@eguardimmo/ui';
import { Building2, CalendarDays, Flag, SlidersHorizontal, UserRound } from 'lucide-react';
import { formatDateFr } from '../../locataires/kit/dates';
import { TASK_SEARCH_FIELDS } from '../model';
import type { TaskSearchField } from '../model';
import { TASK_PRIORITY_OPTIONS } from '../tasks/labels';
import { TASK_COLUMNS } from './AgencyTasksTable';
import { isRangeInvalid } from './tasksCriteria';
import type { TaskCriteria } from './tasksCriteria';

const SEARCH_LABELS: Record<TaskSearchField, string> = { all: 'Tout', title: 'Tâche', property: 'Bien', tenant: 'Locataire' };

const STATUS_OPTIONS = [
  { value: 'open', label: 'À faire' },
  { value: 'done', label: 'Terminées' },
  { value: 'cancelled', label: 'Annulées' },
];

export interface TasksFilterBarProps {
  criteria: TaskCriteria;
  onChange: (patch: Partial<TaskCriteria>) => void;
  total: number | undefined;
  memberOptions: readonly SelectOption[];
  propertyOptions: readonly SelectOption[];
  columns: readonly string[];
  onColumnsChange: (visible: string[]) => void;
}

const labelOf = (options: readonly { value: string; label: string }[], value: string): string | undefined => options.find((option) => option.value === value)?.label;

export function TasksFilterBar({ criteria, onChange, total, memberOptions, propertyOptions, columns, onColumnsChange }: TasksFilterBarProps) {
  const assignees = [{ value: 'me', label: 'Moi' }, ...memberOptions];
  const range = [criteria.dueFrom && `dès le ${formatDateFr(criteria.dueFrom)}`, criteria.dueTo && `avant le ${formatDateFr(criteria.dueTo)}`].filter(Boolean).join(', ');
  const more = Number(criteria.status !== '') + Number(criteria.overdue);

  return (
    <FilterBar
      summary={total === undefined ? undefined : `${String(total)} résultat${total > 1 ? 's' : ''}`}
      end={<ColumnsMenu columns={TASK_COLUMNS} visible={columns} onChange={onColumnsChange} />}
    >
      <ListSearch
        label="Rechercher une tâche"
        placeholder="Tâche, bien, locataire…"
        value={criteria.q}
        onChange={(q) => { onChange({ q }); }}
        fields={TASK_SEARCH_FIELDS.map((value) => ({ value, label: SEARCH_LABELS[value] }))}
        field={criteria.searchIn}
        onFieldChange={(next) => { onChange({ searchIn: TASK_SEARCH_FIELDS.find((value) => value === next) ?? 'all' }); }}
      />
      <FilterButton label="Échéance" icon={CalendarDays} value={range || undefined} onClear={() => { onChange({ dueFrom: '', dueTo: '' }); }}>
        <DateRangeField
          legend="Échéance"
          fromLabel="À partir du"
          toLabel="Avant le (exclu)"
          from={criteria.dueFrom}
          to={criteria.dueTo}
          onFromChange={(dueFrom) => { onChange({ dueFrom }); }}
          onToChange={(dueTo) => { onChange({ dueTo }); }}
          error={isRangeInvalid(criteria) ? 'Cette date doit suivre la date de début.' : undefined}
        />
      </FilterButton>
      <FilterButton label="Assignée à" icon={UserRound} value={labelOf(assignees, criteria.assignee)} onClear={() => { onChange({ assignee: '' }); }}>
        <FilterOptions label="Responsable" single options={assignees} selected={criteria.assignee ? [criteria.assignee] : []} onChange={(selected) => { onChange({ assignee: selected[0] ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Priorité" icon={Flag} value={labelOf(TASK_PRIORITY_OPTIONS, criteria.priority)} onClear={() => { onChange({ priority: '' }); }}>
        <FilterOptions label="Priorité" single options={TASK_PRIORITY_OPTIONS} selected={criteria.priority ? [criteria.priority] : []} onChange={(selected) => { onChange({ priority: TASK_PRIORITY_OPTIONS.find((option) => option.value === selected[0])?.value ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Lié à" icon={Building2} value={labelOf(propertyOptions, criteria.propertyId)} onClear={() => { onChange({ propertyId: '' }); }}>
        <FilterOptions label="Bien" single options={propertyOptions} selected={criteria.propertyId ? [criteria.propertyId] : []} onChange={(selected) => { onChange({ propertyId: selected[0] ?? '' }); }} />
      </FilterButton>
      <FilterButton label="Plus de filtres" icon={SlidersHorizontal} count={more} onClear={() => { onChange({ status: '', overdue: false }); }}>
        <FilterOptions label="État" single options={STATUS_OPTIONS} selected={criteria.status ? [criteria.status] : []} onChange={(selected) => { onChange({ status: selected[0] === 'open' || selected[0] === 'done' || selected[0] === 'cancelled' ? selected[0] : '' }); }} />
        <Checkbox label="En retard seulement" checked={criteria.overdue} onChange={(event) => { onChange({ overdue: event.target.checked }); }} />
      </FilterButton>
    </FilterBar>
  );
}
