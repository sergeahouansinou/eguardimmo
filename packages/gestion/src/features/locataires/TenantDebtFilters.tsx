'use client';

import { Select, TextField } from '@eguardimmo/ui';
import { AGE_FILTERS, isAmountText } from './debtView';

export const ANY = 'tous';

export interface DebtFilterState {
  age: string;
  min: string;
  max: string;
}

export function TenantDebtFilters({ value, onChange }: { value: DebtFilterState; onChange: (next: DebtFilterState) => void }) {
  const amountError = (text: string) => (isAmountText(text) ? undefined : 'Montant invalide, ex. 1 250');
  return (
    <div role="group" aria-label="Filtrer par dette" className="flex flex-wrap items-start gap-2">
      <Select
        label="Ancienneté de la dette"
        hideLabel
        placeholder="Ancienneté : toutes"
        value={value.age}
        onValueChange={(age) => { onChange({ ...value, age }); }}
        options={[{ value: ANY, label: 'Ancienneté : toutes' }, ...AGE_FILTERS.map(({ value: key, label }) => ({ value: key, label }))]}
        className="w-48"
      />
      <div className="w-full sm:w-48">
        <TextField
          label="Dette d’au moins"
          placeholder="Dette d’au moins, ex. 500"
          inputMode="decimal"
          value={value.min}
          error={amountError(value.min)}
          onChange={(event) => { onChange({ ...value, min: event.target.value }); }}
        />
      </div>
      <div className="w-full sm:w-48">
        <TextField
          label="Dette d’au plus"
          placeholder="Dette d’au plus, ex. 2 000"
          inputMode="decimal"
          value={value.max}
          error={amountError(value.max)}
          onChange={(event) => { onChange({ ...value, max: event.target.value }); }}
        />
      </div>
    </div>
  );
}
