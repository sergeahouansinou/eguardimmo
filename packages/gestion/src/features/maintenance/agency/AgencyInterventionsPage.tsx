'use client';

import { SavedViews } from '@eguardimmo/shell';
import { EmptyState, ListCard, ListFooter, ListTabs, PageHeader } from '@eguardimmo/ui';
import { ClipboardList, Plus, Users } from 'lucide-react';
import { useState } from 'react';
import { useDebounced } from '../../finances/invoicing/useDebounced';
import { LinkButton, ListLoading, LoadError, useGestionNavigation } from '../../locataires/kit';
import { useOrgPropertyChoices } from '../../orgapi';
import { useInterventions, useMaintenancePermissions, useSupplierChoices } from '../hooks';
import { MaintenanceGate } from '../MaintenanceGate';
import { INTERVENTION_TABS } from '../model';
import type { InterventionTab } from '../model';
import { maintenancePaths } from '../paths';
import { DEFAULT_INTERVENTION_CRITERIA, readInterventionCriteria, toInterventionQuery } from './interventionsCriteria';
import type { InterventionCriteria } from './interventionsCriteria';
import { InterventionsFilterBar } from './InterventionsFilterBar';
import { InterventionsKpis } from './InterventionsKpis';
import { DEFAULT_INTERVENTION_COLUMNS, InterventionsTable } from './InterventionsTable';

const TAB_LABELS: Record<InterventionTab, string> = { open: 'Ouvertes', done: 'Terminées', archived: 'Archivées' };

export function AgencyInterventionsPage() {
  return (
    <MaintenanceGate>
      <InterventionsList />
    </MaintenanceGate>
  );
}

function InterventionsList() {
  const { Link } = useGestionNavigation();
  const permissions = useMaintenancePermissions();
  const properties = useOrgPropertyChoices();
  const suppliers = useSupplierChoices();
  const [criteria, setCriteria] = useState(DEFAULT_INTERVENTION_CRITERIA);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState(DEFAULT_INTERVENTION_COLUMNS);
  const q = useDebounced(criteria.q, 300);
  const interventions = useInterventions(toInterventionQuery({ ...criteria, q }, page, perPage));
  const data = interventions.data;
  const rows = data?.items ?? [];
  const totals = data?.totals;

  const change = (patch: Partial<InterventionCriteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
  };
  const filtered = JSON.stringify({ ...criteria, sort: 'priority' }) !== JSON.stringify(DEFAULT_INTERVENTION_CRITERIA) || page > 1;

  const body = () => {
    if (interventions.isError) return <div className="p-4"><LoadError title={interventions.error?.message ?? 'Les interventions n’ont pas pu être chargées'} /></div>;
    if (data === undefined) return <div className="p-4"><ListLoading label="Chargement des interventions" /></div>;
    if (rows.length === 0) {
      return (
        <EmptyState icon={ClipboardList} title="Aucune intervention" description={filtered ? 'Aucune intervention ne correspond à ces filtres.' : 'Les signalements des locataires et vos demandes apparaissent ici.'}>
          {permissions.write && !filtered ? <LinkButton href={maintenancePaths.newIntervention} variant="primary" icon={Plus}>Créer une intervention</LinkButton> : null}
        </EmptyState>
      );
    }
    return <InterventionsTable rows={rows} visible={columns} sort={criteria.sort} onSort={(sort) => { change({ sort }); }} />;
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Suivi' }, { label: 'Interventions' }]}
        title="Interventions"
        subtitle="Travaux et dépannages dans les biens sous mandat. Les urgences sont en tête."
        actions={
          <>
            <LinkButton href={maintenancePaths.suppliers} icon={Users}>Prestataires</LinkButton>
            {permissions.write ? <LinkButton href={maintenancePaths.newIntervention} variant="primary" icon={Plus}>Nouvelle intervention</LinkButton> : null}
          </>
        }
      />
      {data?.kpis ? <InterventionsKpis kpis={data.kpis} /> : null}
      <ListCard aria-label="Liste des interventions">
        <ListTabs
          label="Filtrer les interventions"
          value={criteria.tab}
          onValueChange={(value) => { change({ tab: INTERVENTION_TABS.find((tab) => tab === value) ?? 'open', status: '' }); }}
          tabs={INTERVENTION_TABS.map((value) => ({ value, label: TAB_LABELS[value], count: data?.tabs?.[value] }))}
          end={<SavedViews screen="interventions" filters={criteria} onApply={(saved) => { change(readInterventionCriteria(saved)); }} />}
        >
          <InterventionsFilterBar
            criteria={criteria}
            onChange={change}
            total={totals?.total}
            propertyOptions={(properties.data ?? []).map((property) => ({ value: property.id, label: property.name }))}
            supplierOptions={(suppliers.data ?? []).map((supplier) => ({ value: supplier.id, label: supplier.name }))}
            columns={columns}
            onColumnsChange={setColumns}
          />
          {body()}
          {totals === undefined || rows.length === 0 ? null : (
            <ListFooter
              summary={`Affichage de ${String((totals.page - 1) * totals.perPage + 1)} à ${String((totals.page - 1) * totals.perPage + rows.length)} sur ${String(totals.total)}`}
              pageSize={perPage}
              onPageSizeChange={(size) => { setPerPage(size); setPage(1); }}
              page={totals.page}
              hasPrevious={totals.page > 1}
              hasNext={totals.page < totals.lastPage}
              onPrevious={() => { setPage(totals.page - 1); }}
              onNext={() => { setPage(totals.page + 1); }}
            />
          )}
        </ListTabs>
      </ListCard>
    </>
  );
}
