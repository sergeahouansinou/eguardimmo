import { KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CircleCheck, FileText, Wrench } from 'lucide-react';
import type { InterventionKpis } from '../model';
import { moneyText } from '../labels';

const monthName = (month: string): string => new Intl.DateTimeFormat('fr-FR', { month: 'long', timeZone: 'UTC' }).format(new Date(`${month}-01T00:00:00Z`));

const plural = (count: number, one: string, many: string): string => `${String(count)} ${count > 1 ? many : one}`;

export function InterventionsKpis({ kpis }: { kpis: InterventionKpis }) {
  const { open, quotesToSubmit, completedLastMonth } = kpis;
  const first = quotesToSubmit.first;
  const month = monthName(completedLastMonth.month);
  return (
    <KpiGrid>
      <KpiCard label="Interventions ouvertes" value={String(open.count)} detail={plural(open.urgent, 'urgente', 'urgentes')} icon={Wrench} />
      <KpiCard
        label="Devis à soumettre"
        value={String(quotesToSubmit.count)}
        detail={first ? `${[first.title, first.unit?.reference].filter(Boolean).join(', ')} · ${moneyText(first.amount)}` : undefined}
        icon={FileText}
      />
      <KpiCard
        label={`Terminées en ${month}`}
        value={String(completedLastMonth.count)}
        detail={completedLastMonth.averageDays === null ? undefined : `délai moyen de ${plural(completedLastMonth.averageDays, 'jour', 'jours')}`}
        icon={CircleCheck}
      />
    </KpiGrid>
  );
}
