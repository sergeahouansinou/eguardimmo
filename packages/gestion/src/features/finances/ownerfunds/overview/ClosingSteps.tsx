'use client';

import { Alert, Badge, Card, KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CLOSING_REASON_MESSAGES } from '../api/ownerFundsErrors';
import { plural } from '../labels';
import { ownerFundsPaths } from '../paths';
import { useGestionNavigation } from '../../../locataires/kit';
import { formatDateFr } from '../../../locataires/kit/dates';
import { links } from '../../../locataires/kit/links';
import { dashMoney } from './format';
import { lowerMonth } from './months';
import type { ClosingChecklist, ClosingStep } from './schemas';

interface StepView {
  title: string;
  short: string;
  fact: string;
  href: string | null;
}

function view(step: ClosingStep, month: string): StepView {
  switch (step.key) {
    case 'rents_called':
      return {
        title: `Loyers de ${lowerMonth(month)} appelés`,
        short: 'appels de loyer',
        fact: `${plural(step.facts.installments, 'échéance', 'échéances')}, ${dashMoney(step.facts.amount)}${step.facts.upcoming > 0 ? `, ${plural(step.facts.upcoming, 'à venir', 'à venir')}` : ''}`,
        href: '/finances/loyers',
      };
    case 'fees_computed':
      return { title: 'Honoraires calculés', short: 'honoraires', fact: step.facts.fees ? `${dashMoney(step.facts.fees)} TTC` : 'Non calculés', href: ownerFundsPaths.fees };
    case 'collections_reconciled':
      return {
        title: 'Encaissements rapprochés',
        short: 'rapprochement',
        fact: `${plural(step.facts.unmatched_lines, 'ligne de relevé à rapprocher', 'lignes de relevé à rapprocher')}${step.facts.blockers.length > 0 ? ', état de rapprochement à valider' : ''}`,
        href: '/finances/banque',
      };
    case 'arrears_followed':
      return {
        title: 'Dettes relancées',
        short: 'relances',
        fact: `${plural(step.facts.tenants_late, 'locataire en retard', 'locataires en retard')}, ${plural(step.facts.formal_notices, 'mise en demeure', 'mises en demeure')}${step.facts.leases_without_case > 0 ? `, ${plural(step.facts.leases_without_case, 'bail sans dossier', 'baux sans dossier')}` : ''}`,
        href: links.arrears,
      };
    case 'reports_generated':
      return {
        title: 'Comptes rendus générés',
        short: 'comptes rendus',
        fact: `${String(step.facts.to_generate + step.facts.draft)} à générer, ${String(step.facts.generated)} à publier, ${plural(step.facts.published, 'publié', 'publiés')}`,
        href: '/comptes-rendus',
      };
    case 'payouts_prepared':
      return {
        title: 'Reversements préparés',
        short: 'reversements',
        fact: step.facts.to_prepare > 0
          ? `${plural(step.facts.to_prepare, 'mandant à reverser', 'mandants à reverser')}, ${dashMoney(step.facts.to_prepare_amount)}`
          : `${plural(step.facts.transfers, 'virement en cours', 'virements en cours')}, ${dashMoney(step.facts.transfers_amount)}`,
        href: ownerFundsPaths.payouts,
      };
    case 'funds_checked':
      return {
        title: 'Fonds de tiers contrôlés',
        short: 'fonds de tiers',
        fact: `${step.facts.covered ? 'Couverts' : 'Écart de cantonnement'}, excédent ${dashMoney(step.facts.surplus)}${step.facts.reconciled_on ? `, rapproché le ${formatDateFr(step.facts.reconciled_on)}` : ''}`,
        href: ownerFundsPaths.trust,
      };
    case 'period_locked':
      return { title: 'Période verrouillée', short: 'verrouillage', fact: step.done ? 'Plus aucune écriture possible sur ce mois' : `Plus aucune écriture possible sur ${lowerMonth(month)} après verrouillage`, href: null };
  }
}

export function ClosingKpis({ checklist }: { checklist: ClosingChecklist }) {
  const open = checklist.steps.filter((step) => !step.done && step.key !== 'period_locked');
  const payouts = checklist.steps.find((step) => step.key === 'payouts_prepared');
  const amount = payouts?.facts.transfers ? payouts.facts.transfers_amount : payouts?.facts.to_prepare_amount;
  return (
    <KpiGrid>
      <KpiCard label="Avancement" value={`${String(checklist.progress.done)} sur ${String(checklist.progress.total)}`} detail="étapes terminées" />
      <KpiCard label="Points à régler" value={String(open.length)} detail={open.map((step) => view(step, checklist.month).short).join(', ') || 'Aucun'} />
      <KpiCard label="Reversements" value={dashMoney(amount)} detail={payouts?.facts.scheduled_on ? `le ${formatDateFr(payouts.facts.scheduled_on)}` : 'Aucune date prévue'} />
    </KpiGrid>
  );
}

export function ClosingSteps({ checklist }: { checklist: ClosingChecklist }) {
  const { Link } = useGestionNavigation();
  return (
    <>
      {checklist.blockers.length > 0 ? (
        <Alert tone="warning" title="La clôture est bloquée">{`${checklist.blockers.map((blocker) => CLOSING_REASON_MESSAGES[blocker] ?? blocker).join(' ; ')}.`}</Alert>
      ) : null}
      <Card role="region" aria-label="Étapes de la clôture" className="gap-3">
        <h2 className="text-block-title text-fg">Étapes</h2>
        <ol className="flex flex-col">
          {checklist.steps.map((step, index) => {
            const { title, fact, href } = view(step, checklist.month);
            return (
              <li key={step.key} className="flex flex-wrap items-center gap-3 border-b border-line py-2.5 last:border-b-0">
                <span aria-hidden="true" className="inline-flex size-6 shrink-0 items-center justify-center rounded-full bg-muted text-caption font-semibold text-fg-muted">{index + 1}</span>
                <span className="min-w-0 flex-1">
                  <span className="block text-body-strong text-fg">{title}</span>
                  <span className="block text-caption text-fg-subtle">{fact}</span>
                </span>
                {step.done ? (
                  <Badge tone="success">Fait</Badge>
                ) : href ? (
                  <Link href={href} className="text-body text-action-on-subtle underline-offset-2 hover:underline">
                    Ouvrir <span className="sr-only">{title}</span>
                  </Link>
                ) : (
                  <Badge tone="neutral">À verrouiller</Badge>
                )}
              </li>
            );
          })}
        </ol>
      </Card>
    </>
  );
}
