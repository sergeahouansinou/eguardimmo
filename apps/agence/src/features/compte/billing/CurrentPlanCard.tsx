"use client";

import { Alert, Badge, Button, Card, CardHeader, CardTitle, ConfirmDialog } from "@eguardimmo/ui";
import { useState } from "react";
import { useNotify } from "@/features/kit";
import { formatDate } from "@/features/shared/dates";
import { billingErrorMessage } from "./errors";
import { STATUS_LABELS, STATUS_TONES, intervalName, priceLabel } from "./format";
import type { AccountSubscription, BillingPlans } from "./schemas";
import type { useCancelSubscription, useResumeSubscription } from "./queries";

interface CurrentPlanCardProps {
  subscription: AccountSubscription;
  catalog: BillingPlans;
  canManage: boolean;
  confirming: boolean;
  onConfirmingChange: (confirming: boolean) => void;
  cancel: ReturnType<typeof useCancelSubscription>;
  resume: ReturnType<typeof useResumeSubscription>;
  guard: (error: unknown, replay: () => void) => boolean;
  onChangePlan: () => void;
}

function periodLine(subscription: AccountSubscription): string | null {
  if (subscription.status === "trialing" && subscription.trialEndsAt) return `Fin de l’essai le ${formatDate(subscription.trialEndsAt)}`;
  if (!subscription.periodEnd) return null;
  const end = formatDate(subscription.periodEnd);
  const next = subscription.cancelAtPeriodEnd ? `retour au plan Gratuit le ${end}` : `renouvellement le ${end}`;
  if (!subscription.periodStart) return `${next.charAt(0).toUpperCase()}${next.slice(1)}`;
  return `Période en cours depuis le ${formatDate(subscription.periodStart)} · ${next}`;
}

function tariffOf(subscription: AccountSubscription, catalog: BillingPlans): string | null {
  if (!subscription.paid || !subscription.interval) return null;
  const plan = catalog.plans.find((item) => item.code === subscription.planCode);
  if (!plan) return null;
  return priceLabel(subscription.interval === "year" ? plan.yearly : plan.monthly, catalog.currency, subscription.interval);
}

export function CurrentPlanCard({ subscription, catalog, canManage, confirming, onConfirmingChange, cancel, resume, guard, onChangePlan }: CurrentPlanCardProps) {
  const notify = useNotify();
  const setConfirming = onConfirmingChange;
  const tariff = tariffOf(subscription, catalog);
  const [error, setError] = useState<string | null>(null);
  const period = periodLine(subscription);

  const run = (mutation: CurrentPlanCardProps["cancel"], success: string) => {
    setError(null);
    mutation.mutate(undefined, {
      onSuccess: () => {
        setConfirming(false);
        notify.success(success);
      },
      onError: (failure) => {
        if (guard(failure, () => { run(mutation, success); })) return;
        setConfirming(false);
        setError(billingErrorMessage(failure));
      },
    });
  };

  return (
    <Card role="region" aria-label="Formule actuelle">
      <CardHeader className="flex-wrap">
        <CardTitle as="h2">Formule actuelle</CardTitle>
        <span className="flex flex-wrap items-center gap-2">
          <Badge tone={STATUS_TONES[subscription.status]}>{STATUS_LABELS[subscription.status]}</Badge>
          {canManage ? (
            <Button variant="secondary" size="sm" onClick={onChangePlan}>
              Changer de formule
            </Button>
          ) : null}
        </span>
      </CardHeader>
      <div className="flex min-w-0 flex-col gap-0.5">
        <p className="text-block-title text-fg">{subscription.interval ? `Formule ${subscription.planName}, ${intervalName(subscription.interval)}` : `Formule ${subscription.planName}`}</p>
        {period ? <p className="text-body text-fg-muted">{period}</p> : null}
        {tariff ? <p className="text-body-strong text-fg tabular-nums">{tariff}</p> : null}
      </div>
      <p className="rounded-md border border-line bg-page p-3 text-body text-fg-muted">
        {subscription.paid ? "Prélèvements gérés par Stripe, TVA ajoutée au paiement. " : ""}
        {`La formule est aussi visible et modifiable depuis le badge « ${subscription.planName} » de la barre du haut.`}
      </p>
      {subscription.status === "past_due" ? (
        <Alert tone="danger" title="Paiement en retard">
          Le dernier prélèvement a échoué. Mettez à jour le moyen de paiement : Stripe relance le paiement automatiquement.
        </Alert>
      ) : null}
      {error ? <Alert tone="danger">{error}</Alert> : null}
      {canManage && subscription.paid ? (
        <div className="flex flex-wrap gap-2">
          {subscription.status === "cancelling" ? (
            <Button
              variant="secondary"
              loading={resume.isPending}
              onClick={() => {
                run(resume, "Renouvellement repris");
              }}
            >
              Reprendre le renouvellement
            </Button>
          ) : (
            <Button
              variant="secondary"
              onClick={() => {
                setError(null);
                setConfirming(true);
              }}
            >
              Passer au plan Gratuit
            </Button>
          )}
        </div>
      ) : null}
      <ConfirmDialog
        open={confirming}
        onOpenChange={setConfirming}
        title="Passer au plan Gratuit ?"
        description={
          subscription.periodEnd
            ? `Votre formule reste active jusqu’au ${formatDate(subscription.periodEnd)}, puis l’agence repasse au plan Gratuit. Aucune donnée n’est supprimée.`
            : "Votre formule reste active jusqu’à la fin de la période payée. Aucune donnée n’est supprimée."
        }
        confirmLabel="Arrêter le renouvellement"
        cancelLabel="Garder ma formule"
        tone="danger"
        loading={cancel.isPending}
        onConfirm={() => {
          run(cancel, "Résiliation programmée");
        }}
      />
    </Card>
  );
}
