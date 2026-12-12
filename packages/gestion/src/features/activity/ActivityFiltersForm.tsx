'use client';

import { Button, Select, TextField } from '@eguardimmo/ui';
import { zodResolver } from '@hookform/resolvers/zod';
import { useEffect } from 'react';
import { Controller, useForm, useWatch } from 'react-hook-form';
import { useOrgMembers, useOrgTimezone } from '../orgapi/hooks';
import { todayIn } from '../orgapi/zone';
import { ALL_PERIOD, PERIOD_PRESETS, filterFormSchema, presetOf, presetRange, toFormValues } from './filters';
import type { FilterFormValues } from './filters';
import { SUBJECT_TYPES, typeBadge } from './labels';
import { ACTIVITY_TYPES, EMPTY_FILTERS } from './model';
import type { ActivityFilters } from './model';

const ALL = '';

export interface ActivityFiltersFormProps {
  applied: ActivityFilters;
  showActor: boolean;
  showSubject: boolean;
  onApply: (filters: ActivityFilters) => void;
}

export function ActivityFiltersForm({ applied, showActor, showSubject, onApply }: ActivityFiltersFormProps) {
  const members = useOrgMembers();
  const form = useForm<FilterFormValues, undefined, ActivityFilters>({ resolver: zodResolver(filterFormSchema), defaultValues: toFormValues(applied), mode: 'onSubmit', reValidateMode: 'onChange' });
  const errors = form.formState.errors;
  const actors = members.data?.choices ?? [];
  const timezone = useOrgTimezone();
  const today = timezone.data === undefined ? null : todayIn(timezone.data);
  const [from, to] = useWatch({ control: form.control, name: ['from', 'to'] });

  useEffect(() => {
    form.setValue('type', applied.type ?? '');
  }, [applied.type, form]);

  const submit = form.handleSubmit((filters) => { onApply(filters); });
  const choosePeriod = (value: string) => {
    if (today === null) return;
    const preset = PERIOD_PRESETS.find((candidate) => candidate.value === value);
    const range = preset === undefined ? { from: '', to: '' } : presetRange(preset.days, today);
    form.setValue('from', range.from);
    form.setValue('to', range.to);
    void submit();
  };
  const reset = () => {
    form.reset(toFormValues(EMPTY_FILTERS));
    onApply(EMPTY_FILTERS);
  };

  return (
    <form noValidate aria-label="Filtres du journal" className="flex flex-col gap-3" onSubmit={(event) => { event.stopPropagation(); void submit(event); }}>
      <div className="grid grid-cols-1 items-start gap-2 sm:grid-cols-2 lg:grid-cols-5">
        <Select
          label="Période"
          placeholder="Personnalisée"
          disabled={today === null}
          options={[{ value: ALL_PERIOD, label: 'Toute la période' }, ...PERIOD_PRESETS.map((preset) => ({ value: preset.value, label: preset.label }))]}
          value={today === null ? ALL_PERIOD : presetOf(from, to, today)}
          onValueChange={choosePeriod}
        />
        <TextField label="Du (inclus)" type="date" placeholder="AAAA-MM-JJ" error={errors.from?.message} {...form.register('from')} />
        <TextField label="Au (inclus)" type="date" placeholder="AAAA-MM-JJ" error={errors.to?.message} {...form.register('to')} />
        <Controller
          control={form.control}
          name="type"
          render={({ field }) => (
            <Select label="Type d’action" placeholder="Tous les types" options={[{ value: ALL, label: 'Tous les types' }, ...ACTIVITY_TYPES.map((value) => ({ value, label: typeBadge[value].label }))]} value={field.value} onValueChange={field.onChange} />
          )}
        />
        {showActor && actors.length > 0 ? (
          <Controller
            control={form.control}
            name="actor"
            render={({ field }) => (
              <Select label="Collaborateur" placeholder="Tous les collaborateurs" searchable options={[{ value: ALL, label: 'Tous les collaborateurs' }, ...actors.map((member) => ({ value: member.userId, label: member.name }))]} value={field.value} onValueChange={field.onChange} />
            )}
          />
        ) : null}
        {showSubject ? (
          <>
            <Controller
              control={form.control}
              name="subjectType"
              render={({ field }) => (
                <Select label="Type d’élément" placeholder="Tous les éléments" options={[{ value: ALL, label: 'Tous les éléments' }, ...SUBJECT_TYPES]} value={field.value} onValueChange={field.onChange} error={errors.subjectType?.message} />
              )}
            />
            <TextField label="Identifiant de l’élément" placeholder="Identifiant" error={errors.subjectId?.message} {...form.register('subjectId')} />
          </>
        ) : null}
      </div>
      <div className="flex flex-wrap justify-end gap-2">
        <Button variant="ghost" onClick={reset}>Réinitialiser</Button>
        <Button type="submit">Appliquer les filtres</Button>
      </div>
    </form>
  );
}
