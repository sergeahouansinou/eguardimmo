import { StatCard } from '@eguardimmo/ui';
import { daysBetween, formatDateFr, todayIso } from '../../locataires/kit/dates';
import { moneyText, priorityBadge } from '../labels';
import type { InterventionDetail, Money } from '../model';
import { ceilingExcess } from '../quoteView';

const PENDING = ['reported', 'qualified', 'quoting', 'awaiting_approval', 'approved', 'scheduled', 'in_progress'];

const days = (count: number): string => `${String(count)} jour${count > 1 ? 's' : ''}`;

function dueHint(intervention: InterventionDetail): string | null {
  if (intervention.dueOn === null || !PENDING.includes(intervention.status)) return null;
  const left = daysBetween(todayIso(), intervention.dueOn);
  if (left === 0) return 'aujourd’hui';
  return left > 0 ? `dans ${days(left)}` : `en retard de ${days(-left)}`;
}

export function InterventionFacts({ intervention, ceiling }: { intervention: InterventionDetail; ceiling: Money | null }) {
  const quote = intervention.quotes.at(-1);
  const needsApproval = ceiling !== null && [intervention.estimatedAmount, quote?.totalGross].some((amount) => (amount ? ceilingExcess(amount, ceiling) !== null : false));
  const quoteDetail = quote ? [quote.supplierName ?? intervention.supplier?.name, `le ${formatDateFr(quote.issuedOn)}`].filter(Boolean).join(', ') : null;
  return (
    <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2 lg:grid-cols-4">
      <StatCard compact label="Priorité" value={priorityBadge[intervention.priority].label} />
      <StatCard compact label="Échéance" value={formatDateFr(intervention.dueOn)}>{dueHint(intervention)}</StatCard>
      {quote ? <StatCard compact label="Devis reçu" value={`${moneyText(quote.totalGross)} TTC`}>{quoteDetail}</StatCard> : null}
      {ceiling ? <StatCard compact label="Plafond sans accord" value={moneyText(ceiling)} tone={needsApproval ? 'danger' : 'default'}>{needsApproval ? 'accord du mandant requis' : null}</StatCard> : null}
    </div>
  );
}
