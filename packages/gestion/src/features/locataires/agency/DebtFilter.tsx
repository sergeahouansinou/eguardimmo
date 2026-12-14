'use client';

import { Chip, FilterButton, FilterOptions, TextField } from '@eguardimmo/ui';
import { Wallet } from 'lucide-react';
import { plural } from '../../finances/recovery/debtLabels';
import { recoveryPaths } from '../../finances/recovery/paths';
import { useGestionNavigation } from '../kit/navigation';
import type { TenantPage } from './api/schemas';
import { DEBT_AGES, DEBT_LEVELS, FOLLOW_UPS } from './criteria';
import type { TenantCriteria } from './criteria';

export const debtLevelLabel: Record<(typeof DEBT_LEVELS)[number], string> = {
  in_debt: 'En dette',
  over_one_rent: 'Plus d’un loyer',
  over_three_rents: 'Plus de 3 loyers',
};

export const debtAgeLabel: Record<(typeof DEBT_AGES)[number], string> = {
  '0_30': '0 à 30 jours',
  '31_60': '31 à 60 jours',
  '61_90': '61 à 90 jours',
  over_90: 'Plus de 90 jours',
};

export const followUpLabel: Record<(typeof FOLLOW_UPS)[number], string> = {
  payment_plan: 'Plan d’apurement en cours',
  procedure: 'Procédure engagée',
};

export interface DebtFilterProps {
  criteria: TenantCriteria;
  facets: TenantPage['facets']['debt'] | undefined;
  total: number;
  onChange: (patch: Partial<TenantCriteria>) => void;
}

export function DebtFilter({ criteria, facets, total, onChange }: DebtFilterProps) {
  const { Link } = useGestionNavigation();
  const count = [criteria.debt, criteria.amountMin || criteria.amountMax, criteria.age, criteria.followUp].filter(Boolean).length;
  return (
    <FilterButton label="Dette" icon={Wallet} count={count} onClear={() => { onChange({ debt: null, amountMin: '', amountMax: '', age: null, followUp: null }); }}>
      <div role="group" aria-label="Niveau de dette" className="flex flex-wrap gap-1.5">
        <Chip pressed={criteria.debt === null} onClick={() => { onChange({ debt: null }); }}>
          Tous
        </Chip>
        {DEBT_LEVELS.map((level) => (
          <Chip key={level} pressed={criteria.debt === level} onClick={() => { onChange({ debt: level }); }}>
            {`${debtLevelLabel[level]}${facets ? ` · ${String(facets.situation[level])}` : ''}`}
          </Chip>
        ))}
      </div>
      <fieldset className="grid min-w-0 grid-cols-2 gap-2 border-0 p-0">
        <legend className="mb-1 p-0 text-caption font-semibold tracking-[0.04em] text-fg-muted uppercase">Montant dû</legend>
        <TextField label="De" inputMode="decimal" placeholder="0" value={criteria.amountMin} maxLength={12} onChange={(event) => { onChange({ amountMin: event.target.value }); }} />
        <TextField label="À" inputMode="decimal" placeholder="Sans limite" value={criteria.amountMax} maxLength={12} onChange={(event) => { onChange({ amountMax: event.target.value }); }} />
      </fieldset>
      <FilterOptions
        single
        label="Ancienneté"
        options={DEBT_AGES.map((age) => ({ value: age, label: debtAgeLabel[age], ...(facets ? { count: facets.age[age] } : {}) }))}
        selected={criteria.age ? [criteria.age] : []}
        onChange={(selected) => { onChange({ age: DEBT_AGES.find((age) => age === selected[0]) ?? null }); }}
      />
      <FilterOptions
        single
        label="Suivi"
        options={FOLLOW_UPS.map((step) => ({ value: step, label: followUpLabel[step], ...(facets ? { count: facets.follow_up[step] } : {}) }))}
        selected={criteria.followUp ? [criteria.followUp] : []}
        onChange={(selected) => { onChange({ followUp: FOLLOW_UPS.find((step) => step === selected[0]) ?? null }); }}
      />
      <p className="text-caption text-fg-subtle">
        {plural(total, 'locataire correspond', 'locataires correspondent')}
        {' · '}
        <Link href={recoveryPaths.agedBalance} className="font-semibold text-action-on-subtle hover:underline">
          Ouvrir la balance âgée
        </Link>
      </p>
    </FilterButton>
  );
}
