import { StatCard } from '@eguardimmo/ui';
import { formatDateFr } from '../../locataires/kit/dates';
import { moneyText, priorityBadge } from '../labels';
import type { InterventionDetail } from '../model';
import { ceilingExcess } from '../quoteView';

export function KpiStrip({ intervention }: { intervention: InterventionDetail }) {
  const quote = intervention.quotes.at(-1);
  const ceiling = intervention.ceilingAmount;
  const needsApproval = ceiling !== null && [intervention.estimatedAmount, quote?.totalGross].some((amount) => (amount ? ceilingExcess(amount, ceiling) !== null : false));
  return (
    <div className="grid grid-cols-1 gap-2 sm:grid-cols-2 lg:grid-cols-4">
      <StatCard compact label="Priorité" value={priorityBadge[intervention.priority].label} />
      <StatCard compact label="Échéance" value={formatDateFr(intervention.dueOn)} />
      {quote ? <StatCard compact label="Devis reçu" value={`${moneyText(quote.totalGross)} TTC`}>{`le ${formatDateFr(quote.issuedOn)}`}</StatCard> : null}
      {ceiling ? <StatCard compact label="Plafond sans accord" value={moneyText(ceiling)}>{needsApproval ? 'accord du mandant requis' : null}</StatCard> : null}
    </div>
  );
}
