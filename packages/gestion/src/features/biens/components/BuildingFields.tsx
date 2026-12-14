'use client';

import { Select, TextField } from '@eguardimmo/ui';
import type { FieldProps } from '../hooks/useZodForm';
import { HEATING_ENERGIES, HEATING_MODES } from '../lib/heating';

const UNSET = 'unset';

function choices(labels: Readonly<Record<string, string>>, current: string) {
  const known = Object.entries(labels).map(([value, label]) => ({ value, label }));
  const extra = current === '' || current in labels ? [] : [{ value: current, label: current }];
  return [{ value: UNSET, label: 'Non renseigné' }, ...known, ...extra];
}

export interface BuildingFieldsProps {
  floors: FieldProps;
  mode: string;
  energy: string;
  onMode: (value: string) => void;
  onEnergy: (value: string) => void;
}

export function BuildingFields({ floors, mode, energy, onMode, onEnergy }: BuildingFieldsProps) {
  return (
    <>
      <TextField label="Étages de l’immeuble" placeholder="5" inputMode="numeric" {...floors} />
      <Select label="Mode de chauffage" placeholder="Non renseigné" options={choices(HEATING_MODES, mode)} value={mode === '' ? UNSET : mode} onValueChange={(next) => { onMode(next === UNSET ? '' : next); }} />
      <Select label="Énergie de chauffage" placeholder="Non renseignée" options={choices(HEATING_ENERGIES, energy)} value={energy === '' ? UNSET : energy} onValueChange={(next) => { onEnergy(next === UNSET ? '' : next); }} />
    </>
  );
}
