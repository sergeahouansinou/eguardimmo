import { DescriptionList, SectionCard } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { basisLabel, moneyText, originLabel, responsibilityLabel, urgencyLabel } from '../labels';
import type { InterventionDetail, Term } from '../model';

export function DescriptionCard({ intervention, natures }: { intervention: InterventionDetail; natures: readonly Term[] }) {
  const nature = natures.find((term) => term.id === intervention.natureTermId)?.label ?? '—';
  return (
    <SectionCard id="description" title="Description">
      <p className="text-body text-fg [overflow-wrap:anywhere]">{intervention.description}</p>
      <div className="border-t border-line pt-2">
        <DescriptionList
          termWidth="150px"
          items={[
            { term: 'Référence', detail: intervention.reference },
            { term: 'Nature', detail: nature },
            { term: 'Responsabilité', detail: responsibilityLabel[intervention.responsibility] },
            { term: 'Origine', detail: originLabel[intervention.origin] },
            ...(intervention.reportedUrgency ? [{ term: 'Urgence signalée', detail: urgencyLabel[intervention.reportedUrgency] }] : []),
            ...(intervention.room ? [{ term: 'Pièce', detail: intervention.room }] : []),
            ...(intervention.availability ? [{ term: 'Disponibilités', detail: intervention.availability }] : []),
            ...(intervention.estimatedAmount ? [{ term: 'Estimation', detail: moneyText(intervention.estimatedAmount) }] : []),
            ...(intervention.committedAmount ? [{ term: 'Engagé', detail: moneyText(intervention.committedAmount) }] : []),
            ...(intervention.approvalBasis ? [{ term: 'Base d’engagement', detail: basisLabel[intervention.approvalBasis] }] : []),
            ...(intervention.emergencyReason ? [{ term: 'Motif d’urgence', detail: intervention.emergencyReason }] : []),
            ...(intervention.declineNote ? [{ term: 'Classement sans suite', detail: intervention.declineNote }] : []),
            ...(intervention.completedOn ? [{ term: 'Terminée le', detail: `${formatDateFr(intervention.completedOn)}${intervention.completionNote ? ` : ${intervention.completionNote}` : ''}` }] : []),
          ]}
        />
      </div>
    </SectionCard>
  );
}
