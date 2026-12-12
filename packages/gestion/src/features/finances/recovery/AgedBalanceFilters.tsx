'use client';

import { Select, TextField } from '@eguardimmo/ui';
import { BUCKET_LABEL } from './AgedBalanceKpis';
import { ALL, isBucketFilter } from './agedBalanceView';
import type { BalanceFilters, Choice } from './agedBalanceView';
import { AGING_BUCKETS } from './model';
import { SearchInput } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';

const bucketOptions = [{ value: ALL, label: 'Toutes les tranches' }, ...AGING_BUCKETS.map((bucket) => ({ value: bucket, label: BUCKET_LABEL[bucket] }))];

export function AgedBalanceFilters({
  asOf,
  filters,
  minimumInvalid,
  mandants,
  properties,
  onChange,
}: {
  asOf: string;
  filters: BalanceFilters;
  minimumInvalid: boolean;
  mandants: readonly Choice[];
  properties: readonly Choice[];
  onChange: (next: BalanceFilters) => void;
}) {
  return (
    <div className="flex flex-col gap-2 print:hidden">
      <SearchInput label="Filtrer la balance" placeholder="Locataire, bien, mandant…" value={filters.term} onValueChange={(term) => { onChange({ ...filters, term }); }} />
      <div className="grid grid-cols-1 items-end gap-2 sm:grid-cols-2 lg:grid-cols-5">
        <TextField label="Date d’arrêté" hideLabel placeholder="Date d’arrêté" readOnly value={`Arrêté au ${formatDateFr(asOf)}`} />
        <Select label="Tranche" hideLabel placeholder="Tranche" value={filters.bucket} onValueChange={(bucket) => { if (isBucketFilter(bucket)) onChange({ ...filters, bucket }); }} options={bucketOptions} />
        <Select label="Mandant" hideLabel placeholder="Mandant" value={filters.mandantId} onValueChange={(mandantId) => { onChange({ ...filters, mandantId }); }} searchable searchPlaceholder="Rechercher un mandant" options={[{ value: ALL, label: 'Tous les mandants' }, ...mandants]} />
        <Select label="Immeuble" hideLabel placeholder="Immeuble" value={filters.propertyId} onValueChange={(propertyId) => { onChange({ ...filters, propertyId }); }} searchable searchPlaceholder="Rechercher un immeuble" options={[{ value: ALL, label: 'Tous les immeubles' }, ...properties]} />
        <TextField
          label="Montant minimum"
          hideLabel
          placeholder="Montant minimum, ex. 500"
          inputMode="decimal"
          value={filters.minimumText}
          error={minimumInvalid ? 'Saisissez un montant, ex. 500 ou 450,50' : undefined}
          onChange={(event) => { onChange({ ...filters, minimumText: event.target.value }); }}
        />
      </div>
    </div>
  );
}
