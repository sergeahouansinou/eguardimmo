'use client';

import { Button, Count, ExportButton, Icon } from '@eguardimmo/ui';
import { SlidersHorizontal } from 'lucide-react';
import { FILTER_KEYS, DEFAULT_CRITERIA } from './criteria';
import type { TenantCriteria } from './criteria';
import { debtLevelLabel } from './DebtFilter';
import { stateLabel, TenantSearch } from './TenantsFilters';
import { AddTenantButton } from './TenantsHeader';

export interface TenantsBarProps {
  count: number | undefined;
  criteria: TenantCriteria;
  canExport: boolean;
  onChange: (patch: Partial<TenantCriteria>) => void;
  onShowFilters: () => void;
  onExport: () => void;
}

export function TenantsBar({ count, criteria, canExport, onChange, onShowFilters, onExport }: TenantsBarProps) {
  const active = FILTER_KEYS.filter((key) => key !== 'searchIn' && key !== 'search' && criteria[key] !== DEFAULT_CRITERIA[key]).length;
  const debt = criteria.debt ? debtLevelLabel[criteria.debt] : criteria.view === 'debt' ? 'En dette' : 'Toutes';
  const situation = criteria.situation ? stateLabel[criteria.situation] : 'Toutes';
  return (
    <>
      <span className="flex shrink-0 items-center gap-2 text-body-strong font-semibold text-fg">
        Locataires
        {count === undefined ? null : <Count value={count} />}
      </span>
      <span className="flex w-64 shrink-0">
        <TenantSearch criteria={criteria} onChange={onChange} />
      </span>
      <Button variant="secondary" className="shrink-0" onClick={onShowFilters}>
        <Icon icon={SlidersHorizontal} />
        Filtres
        {active > 0 ? <Count value={active} tone="active" /> : null}
      </Button>
      <span className="hidden shrink-0 text-caption text-fg-subtle lg:inline">{`Dette : ${debt.toLowerCase()} · Situation : ${situation.toLowerCase()}`}</span>
      <span className="ml-auto flex shrink-0 items-center gap-2">
        <ExportButton disabled={!canExport} onExport={onExport} />
        <AddTenantButton />
      </span>
    </>
  );
}
