'use client';

import { Alert, Button, Card, CardTitle, EmptyState, PageHeader } from '@eguardimmo/ui';
import { FileText } from 'lucide-react';
import { useState } from 'react';
import { OwnerFundsGate } from '../parts';
import { moneyText, plural } from '../labels';
import { useFeesOverview } from '../overview/hooks';
import { currentMonth } from '../overview/months';
import { ownerFundsPaths } from '../paths';
import { EMPTY_DRAFT, draftFromMandate, fieldErrorsOf, toProposal } from './form';
import type { SimulationDraft, SimulationErrors } from './form';
import { useFeeMandates, useSimulateFees } from './hooks';
import type { FeeMandateOption, FeeProposal } from './model';
import { SimulationForm } from './SimulationForm';
import { SimulationResult } from './SimulationResult';
import { ListLoading, LinkButton, errorMessage, useGestionNavigation } from '../../../locataires/kit';

const FORM_ID = 'bareme-simulation';

const SECTIONS = [
  { id: 'mandat-concerne', label: 'Mandat concerné' },
  { id: 'gestion-courante', label: 'Gestion courante' },
  { id: 'prestations-annexes', label: 'Prestations annexes' },
  { id: 'simulation', label: 'Simulation' },
  { id: 'avenant', label: 'Avenant' },
];

function portfolioOf(rows: readonly { unit_count: number; last_month_called: { amount: number; currency: FeeMandateOption['currency'] } }[]): string | null {
  const [row] = rows;
  return row ? `${plural(row.unit_count, 'lot', 'lots')}, loyers de ${moneyText(row.last_month_called)} par mois, charges comprises.` : null;
}

function SimulationScreen({ mandates }: { mandates: readonly FeeMandateOption[] }) {
  const { search } = useGestionNavigation();
  const requested = search.get('mandat');
  const initial = mandates.find((mandate) => mandate.id === requested);
  const [draft, setDraft] = useState<SimulationDraft>(initial ? draftFromMandate(initial, EMPTY_DRAFT.months) : EMPTY_DRAFT);
  const [errors, setErrors] = useState<SimulationErrors>({});
  const [last, setLast] = useState<FeeProposal | null>(null);
  const simulate = useSimulateFees();
  const selected = mandates.find((mandate) => mandate.id === draft.mandateId);

  const run = (proposal: FeeProposal, currency: FeeMandateOption['currency']) => {
    setLast(proposal);
    simulate.mutate(proposal, { onError: (error) => { setErrors(fieldErrorsOf(error, currency)); } });
  };

  const submit = () => {
    const outcome = toProposal(draft, selected?.currency ?? 'EUR');
    if ('errors' in outcome) {
      setErrors(outcome.errors);
      return;
    }
    setErrors({});
    run(outcome.proposal, selected?.currency ?? 'EUR');
  };

  const change = (patch: Partial<SimulationDraft>) => {
    if (simulate.isError) simulate.reset();
    setDraft((previous) => ({ ...previous, ...patch }));
    setErrors({});
  };

  const overview = useFeesOverview({ month: currentMonth() }).data;
  const portfolio = portfolioOf(overview?.rows.filter((row) => row.mandate.id === draft.mandateId) ?? []);
  const required = [draft.mandateId, draft.kind === 'percentage' ? draft.rate : draft.flat, draft.base];
  const filled = required.filter((value) => value.trim() !== '').length;
  const amendment = draft.mandateId === '' ? ownerFundsPaths.amendment : `${ownerFundsPaths.amendment}?mandat=${encodeURIComponent(draft.mandateId)}`;

  const fieldErrors = Object.keys(errors).length > 0;
  const outcome = simulate.data ?? null;
  return (
    <>
      <Alert tone="info" title="Simulation en lecture seule">
        Rien n’est modifié ni facturé. Pour appliquer un nouveau barème, passez un avenant signé par le mandant : il n’est jamais rétroactif.
      </Alert>
      <nav aria-label="Sections du formulaire" className="flex flex-wrap items-center gap-x-3 gap-y-1 text-caption">
        <span className="text-fg-subtle">Aller à</span>
        {SECTIONS.map((section) => (
          <a key={section.id} href={`#${section.id}`} className="text-action-on-subtle underline-offset-2 hover:underline">{section.label}</a>
        ))}
      </nav>
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.4fr)]">
        <SimulationForm
          formId={FORM_ID}
          portfolio={portfolio}
          mandates={mandates}
          selected={selected}
          draft={draft}
          errors={errors}
          pending={simulate.isPending}
          onMandate={(id) => {
            const next = mandates.find((mandate) => mandate.id === id);
            setErrors({});
            simulate.reset();
            setDraft((previous) => (next ? draftFromMandate(next, previous.months) : previous));
          }}
          onChange={change}
          onSubmit={submit}
        />
        <div className="flex min-w-0 flex-col gap-3">
          <div id="simulation" className="min-w-0">
            <SimulationResult
              pending={simulate.isPending}
              error={simulate.isError && !fieldErrors ? simulate.error : null}
              simulation={outcome}
              onRetry={() => { if (last !== null) run(last, selected?.currency ?? 'EUR'); }}
            />
          </div>
          <Card id="avenant" role="region" aria-label="Avenant">
            <CardTitle as="h2">Avenant</CardTitle>
            <p className="text-body text-fg-muted">{`L’avenant signé par ${selected?.mandantName ?? 'le mandant'} se joint à l’écran Avenant, avec sa date d’entrée en vigueur.`}</p>
          </Card>
        </div>
      </div>
      {simulate.isError && fieldErrors ? <Alert tone="danger" title="Certains champs sont invalides">{errorMessage(simulate.error)}</Alert> : null}
      <div className="flex flex-wrap items-center justify-between gap-2 border-t border-line pt-3">
        <span className="text-caption text-fg-subtle" aria-live="polite">{`${String(filled)} champs obligatoires sur ${String(required.length)} remplis`}</span>
        <span className="flex flex-wrap gap-2">
          <LinkButton href={ownerFundsPaths.fees} variant="secondary">Annuler</LinkButton>
          <LinkButton href={amendment} variant="secondary">Passer un avenant</LinkButton>
          <Button type="submit" form={FORM_ID} loading={simulate.isPending}>Simuler le barème</Button>
        </span>
      </div>
    </>
  );
}

function MandateLoader() {
  const mandates = useFeeMandates();
  if (mandates.isPending && !mandates.isError) return <ListLoading label="Chargement des mandats" />;
  if (mandates.isError) {
    return (
      <Alert tone="danger" title="Les mandats n’ont pas pu être chargés">
        <span className="[overflow-wrap:anywhere]">{errorMessage(mandates.error)}</span>{' '}
        <Button variant="secondary" size="sm" onClick={mandates.retry}>Réessayer</Button>
      </Alert>
    );
  }
  const items = mandates.data ?? [];
  if (items.length === 0) {
    return (
      <EmptyState icon={FileText} title="Aucun mandat actif" description="La simulation porte sur un mandat actif. Créez ou activez un mandat pour simuler son barème.">
        <LinkButton href="/mandats" variant="secondary">Voir les mandats</LinkButton>
      </EmptyState>
    );
  }
  return <SimulationScreen mandates={items} />;
}

function SimulationHeader() {
  const { Link } = useGestionNavigation();
  return (
    <PageHeader
      Link={Link}
      breadcrumb={[{ label: 'Honoraires', href: ownerFundsPaths.fees }, { label: 'Barème' }]}
      title="Barème des honoraires"
      subtitle="Les honoraires se règlent mandat par mandat. Toute modification passe par un avenant signé du mandant."
    />
  );
}

export function SimulationPage() {
  return (
    <OwnerFundsGate>
      <SimulationHeader />
      <MandateLoader />
    </OwnerFundsGate>
  );
}
