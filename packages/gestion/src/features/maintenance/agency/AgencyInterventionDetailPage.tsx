'use client';

import { Alert, Badge } from '@eguardimmo/ui';
import { useState } from 'react';
import { ListLoading, LoadError, NotFoundPanel, PageHeader } from '../../locataires/kit';
import { interventionMenu } from '../actionMenu';
import { interventionActions, submittableQuote } from '../actions';
import { MaintenanceApiError } from '../api/maintenanceErrors';
import { FilesCard } from '../cards/FilesCard';
import { HeaderActions } from '../cards/HeaderActions';
import { InvoicesCard } from '../cards/InvoicesCard';
import { QuotesCard } from '../cards/QuotesCard';
import { VisitsCard } from '../cards/VisitsCard';
import { DialogHost } from '../dialogs/DialogHost';
import type { DialogRequest } from '../dialogs/DialogHost';
import { useIntervention, useInterventionContext, useMaintenancePermissions, useNatureTerms } from '../hooks';
import { interventionSubtitle, isTerminal, priorityBadge, statusBadge } from '../labels';
import { MaintenanceGate } from '../MaintenanceGate';
import type { InterventionDetail } from '../model';
import { maintenancePaths } from '../paths';
import { AgencyTimeline } from './AgencyTimeline';
import { DescriptionCard } from './DescriptionCard';
import { InterventionAside } from './InterventionAside';
import { InterventionFacts } from './InterventionFacts';
import { agencyPriorityTone } from './InterventionsTable';

export function AgencyInterventionDetailPage({ id }: { id: string }) {
  return (
    <MaintenanceGate>
      <Detail id={id} />
    </MaintenanceGate>
  );
}

function Detail({ id }: { id: string }) {
  const query = useIntervention(id);
  if (query.isPending && !query.isError) return <ListLoading label="Chargement de l’intervention" />;
  if (query.error instanceof MaintenanceApiError && query.error.kind === 'not_found') {
    return <NotFoundPanel title="Intervention introuvable" description="Cette intervention n’existe pas ou n’appartient pas à votre organisation." backHref={maintenancePaths.interventions} backLabel="Retour aux interventions" />;
  }
  if (query.isError || !query.data) return <LoadError title={query.error?.message ?? 'L’intervention n’a pas pu être chargée'} />;
  return <Loaded intervention={query.data} />;
}

function Loaded({ intervention }: { intervention: InterventionDetail }) {
  const permissions = useMaintenancePermissions();
  const natures = useNatureTerms();
  const context = useInterventionContext(intervention.ceilingAmount === null && !isTerminal(intervention.status) ? intervention.unitId : null);
  const [open, setOpen] = useState<{ request: DialogRequest; snapshot: InterventionDetail } | null>(null);
  const actions = interventionActions(intervention, permissions);
  const show = (request: DialogRequest) => { setOpen({ request, snapshot: intervention }); };
  const ceiling = intervention.ceilingAmount ?? context.data?.worksLimit ?? null;
  const toSubmit = !isTerminal(intervention.status) && intervention.quotes.some((quote) => quote.status === 'received');
  const unit = intervention.unit?.reference;

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Interventions', href: maintenancePaths.interventions }, { label: intervention.title }]}
        title={unit ? `${intervention.title}, ${unit}` : intervention.title}
        subtitle={interventionSubtitle(intervention)}
        badges={
          <>
            <Badge tone={agencyPriorityTone[intervention.priority]}>{priorityBadge[intervention.priority].label}</Badge>
            {toSubmit ? <Badge tone="warning">Devis à soumettre</Badge> : <Badge tone={statusBadge[intervention.status].tone}>{statusBadge[intervention.status].label}</Badge>}
          </>
        }
        actions={<HeaderActions intervention={intervention} menu={interventionMenu(intervention, actions, show)} quote={submittableQuote(intervention, permissions)} occupantFallback />}
      />
      {ceiling && intervention.estimatedAmount && intervention.estimatedAmount.amount > ceiling.amount ? (
        <Alert tone="warning" title="Estimation supérieure au plafond du mandat">L’accord du mandant est requis avant d’engager les travaux.</Alert>
      ) : null}
      <InterventionFacts intervention={intervention} ceiling={ceiling} />
      <div className="grid grid-cols-1 items-start gap-3.5 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <div className="flex min-w-0 flex-col gap-3.5">
          <DescriptionCard intervention={intervention} natures={natures.data ?? []} />
          <AgencyTimeline intervention={intervention} canComment={actions.comment} ceiling={ceiling} />
          <QuotesCard intervention={intervention} canAdd={actions.addQuote} canWrite={permissions.write} onAdd={() => { show({ name: 'quote' }); }} onDecide={(approval) => { show({ name: 'decision', approval }); }} />
          <VisitsCard intervention={intervention} canAdd={actions.addVisit} canWrite={permissions.write} onAdd={() => { show({ name: 'visit' }); }} />
          <FilesCard intervention={intervention} canAdd={actions.addFile} canWrite={permissions.write} onAdd={() => { show({ name: 'file' }); }} withNames />
          <InvoicesCard
            intervention={intervention}
            permissions={permissions}
            canRecord={actions.recordInvoice}
            onRecord={() => { show({ name: 'invoice' }); }}
            onAllocate={(invoice) => { show({ name: 'allocate', invoice }); }}
            onPay={(invoice) => { show({ name: 'pay', invoice }); }}
          />
        </div>
        <aside className="flex min-w-0 flex-col gap-3.5">
          <InterventionAside intervention={intervention} />
        </aside>
      </div>
      <DialogHost request={open?.request ?? null} intervention={open?.snapshot ?? intervention} onClose={() => { setOpen(null); }} />
    </>
  );
}
