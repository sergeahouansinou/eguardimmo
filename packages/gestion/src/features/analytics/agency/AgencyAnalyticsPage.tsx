'use client';

import { ExportButton, FilterBar, FilterButton, FilterOptions, ListCard, PageHeader } from '@eguardimmo/ui';
import type { FilterOption } from '@eguardimmo/ui';
import { Building2, CalendarDays, UserRound } from 'lucide-react';
import { useState } from 'react';
import { saveBlob } from '../../finances/rent/download';
import { useGestionNavigation } from '../../locataires/kit';
import { ActionError } from '../../orgapi/ActionError';
import { QueryState } from '../../orgapi/QueryState';
import { useOrgPermission, useOrgTimezone } from '../../orgapi/hooks';
import { todayIn } from '../../orgapi/zone';
import { useAgencyAnalytics, useAnalyticsRetry, useExportAgencyAnalytics } from '../hooks';
import { AgencyKpis, OccupancyRingCard, RevenueChartCard } from './AgencyAnalyticsCards';
import { AgencyMandantsTable } from './AgencyMandantsTable';
import { DEFAULT_PRESET, PRESETS, presetPeriod } from './model';
import type { Preset } from './model';
import type { AgencyAnalyticsQuery } from './schemas';

export function AgencyAnalyticsPage() {
  const { Link } = useGestionNavigation();
  const timezone = useOrgTimezone();
  const retry = useAnalyticsRetry();
  const exportPermission = useOrgPermission('reporting_finance_export');
  const [preset, setPreset] = useState<Preset>(DEFAULT_PRESET);
  const [mandant, setMandant] = useState<FilterOption | null>(null);
  const [property, setProperty] = useState<FilterOption | null>(null);
  const [failure, setFailure] = useState<unknown>(null);
  const exporter = useExportAgencyAnalytics();

  const query: AgencyAnalyticsQuery | null =
    timezone.data === undefined
      ? null
      : { ...presetPeriod(preset, todayIn(timezone.data)), ...(mandant ? { mandant: mandant.value } : {}), ...(property ? { property: property.value } : {}) };
  const analytics = useAgencyAnalytics(query);
  const data = analytics.data;
  const mandants: FilterOption[] = (data?.facets.mandants ?? []).map((item) => ({ value: item.id, label: item.name ?? 'Mandant sans nom' }));
  const properties: FilterOption[] = (data?.facets.properties ?? []).map((item) => ({ value: item.id, label: `${item.name}, ${item.city}` }));
  const chosenPeriod = PRESETS.find((item) => item.value === preset)?.label;

  const exportReport = async () => {
    if (query === null) return;
    setFailure(null);
    try {
      saveBlob(await exporter.mutateAsync(query), `analytique-${query.from}-${query.to}.csv`);
    } catch (error) {
      setFailure(error);
    }
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Pilotage' }, { label: 'Analytique' }]}
        title="Analytique"
        subtitle="Revenus, dépenses et occupation du portefeuille, par mandant ou par immeuble."
        actions={exportPermission.read ? <ExportButton label="Exporter le rapport" disabled={query === null || exporter.isPending} onExport={() => { void exportReport(); }} /> : null}
      />
      {failure === null ? null : <ActionError title="Export impossible" error={failure} />}
      <ListCard aria-label="Filtres de l’analytique">
        <FilterBar>
          <FilterButton label="Période" icon={CalendarDays} value={chosenPeriod}>
            <FilterOptions label="Période" single options={[...PRESETS]} selected={[preset]} onChange={(next) => { setPreset(PRESETS.find((item) => item.value === next[0])?.value ?? DEFAULT_PRESET); }} />
          </FilterButton>
          <FilterButton label="Mandant" icon={UserRound} value={mandant?.label} onClear={() => { setMandant(null); }}>
            <FilterOptions label="Mandant" single options={mandants} selected={mandant ? [mandant.value] : []} onChange={(next) => { setMandant(mandants.find((item) => item.value === next[0]) ?? null); }} />
          </FilterButton>
          <FilterButton label="Immeuble ou adresse" icon={Building2} value={property?.label} onClear={() => { setProperty(null); }}>
            <FilterOptions label="Immeuble ou adresse" single options={properties} selected={property ? [property.value] : []} onChange={(next) => { setProperty(properties.find((item) => item.value === next[0]) ?? null); }} />
          </FilterButton>
        </FilterBar>
      </ListCard>
      <QueryState query={analytics} label="Chargement de l’analytique" title="Impossible de charger l’analytique" onRetry={retry} />
      {query === null || data === undefined ? null : (
        <>
          <AgencyKpis kpis={data.kpis} />
          <div className="grid min-w-0 grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
            <RevenueChartCard analytics={data} />
            <OccupancyRingCard occupancy={data.occupancy} />
          </div>
          <AgencyMandantsTable rows={data.mandants} />
        </>
      )}
    </>
  );
}
