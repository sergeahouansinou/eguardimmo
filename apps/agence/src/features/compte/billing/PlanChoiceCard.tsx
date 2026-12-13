"use client";

import type { Currency } from "@eguardimmo/api";
import { Alert, Badge, Button, Card, CardHeader, CardTitle, SegmentedControl, cx } from "@eguardimmo/ui";
import { useState } from "react";
import { ActionDialog, SummaryLines } from "@/features/kit";
import { formatMoney } from "@/features/shared/money";
import { offeredMonths, otherIntervalPrice, planFeatures, priceLabel } from "./format";
import { usePlanChangeAction } from "./planChange";
import type { useChangeSubscriptionPlan } from "./queries";
import type { AccountSubscription, BillingPlan, BillingPlans, Interval, PlanChoice } from "./schemas";

interface PlanChoiceCardProps {
  subscription: AccountSubscription;
  catalog: BillingPlans;
  canManage: boolean;
  change: ReturnType<typeof useChangeSubscriptionPlan>;
  guard: (error: unknown, replay: () => void) => boolean;
  onCheckout: (choice: PlanChoice, plan: BillingPlan) => void;
  onDowngrade: () => void;
}

function isCurrent(plan: BillingPlan, subscription: AccountSubscription, interval: Interval): boolean {
  if (plan.code !== subscription.planCode) return false;
  return subscription.paid ? subscription.interval === interval : plan.monthly === 0;
}

function unavailableReason(catalog: BillingPlans, canManage: boolean): string | null {
  if (!canManage) return "Seuls le titulaire et les administrateurs de l’agence changent de formule.";
  if (!catalog.onlinePayment) return "Le paiement en ligne de l’abonnement n’est pas encore ouvert dans la devise de votre agence. Contactez le support pour changer de formule.";
  return null;
}

export function PlanChoiceCard({ subscription, catalog, canManage, change, guard, onCheckout, onDowngrade }: PlanChoiceCardProps) {
  const [interval, setInterval] = useState<Interval>(subscription.interval ?? "month");
  const [target, setTarget] = useState<BillingPlan | null>(null);
  const action = usePlanChangeAction(change, guard);
  const currency: Currency = catalog.currency;
  const blocked = unavailableReason(catalog, canManage);
  const offered = Math.max(0, ...catalog.plans.map(offeredMonths));
  const intervalOptions = [
    { value: "month", label: "Mensuel" },
    { value: "year", label: offered > 0 ? `Annuel, ${String(offered)} mois offerts` : "Annuel" },
  ] as const;

  const confirm = (plan: BillingPlan) => {
    action.run({ plan: plan.code, interval }, () => {
      setTarget(null);
    });
  };

  const choose = (plan: BillingPlan) => {
    action.reset();
    if (subscription.paid) setTarget(plan);
    else onCheckout({ plan: plan.code, interval }, plan);
  };

  return (
    <Card role="region" aria-label="Formules">
      <CardHeader className="flex-wrap">
        <CardTitle as="h2">Formules</CardTitle>
        <SegmentedControl
          label="Périodicité"
          options={intervalOptions}
          value={interval}
          onValueChange={(value) => {
            setInterval(value === "year" ? "year" : "month");
          }}
        />
      </CardHeader>
      {blocked ? <Alert tone="info">{blocked}</Alert> : null}
      <div className="grid gap-3 sm:grid-cols-3">
        {catalog.plans.map((plan) => {
          const current = isCurrent(plan, subscription, interval);
          const free = plan.monthly === 0;
          const amount = interval === "year" ? plan.yearly : plan.monthly;
          const leaving = free && subscription.paid;
          return (
            <section
              key={plan.code}
              aria-label={`Formule ${plan.name}`}
              className={cx("flex min-w-0 flex-col gap-2 rounded-md border p-3", current ? "border-action bg-action-subtle" : "border-line")}
            >
              <div className="flex flex-wrap items-center justify-between gap-1">
                <h3 className="text-body-strong text-fg">{plan.name}</h3>
                {current ? <Badge tone="info">Actuelle</Badge> : null}
                {!current && interval === "year" && offeredMonths(plan) > 0 ? <Badge tone="success">{`${String(offeredMonths(plan))} mois offerts`}</Badge> : null}
              </div>
              <p className="flex flex-col text-block-title text-fg">
                {free ? `${formatMoney(0, currency)} HT` : priceLabel(amount, currency, interval)}
                <span className="text-caption font-normal text-fg-subtle">{free ? "sans engagement" : otherIntervalPrice(plan, interval, currency)}</span>
              </p>
              <ul className="flex flex-1 list-disc flex-col gap-0.5 pl-4 text-body text-fg-muted">
                {planFeatures(plan.entitlements, "card").map((feature) => (
                  <li key={feature}>{feature}</li>
                ))}
              </ul>
              {current ? (
                <Button variant="secondary" disabled>
                  Formule actuelle
                </Button>
              ) : leaving ? (
                <Button variant="secondary" disabled={!canManage || subscription.status === "cancelling"} onClick={onDowngrade}>
                  {subscription.status === "cancelling" ? "Retour à Gratuit programmé" : `Passer à ${plan.name}`}
                </Button>
              ) : free ? null : (
                <Button
                  variant={plan.code === "gold" ? "primary" : "secondary"}
                  disabled={blocked !== null}
                  onClick={() => {
                    choose(plan);
                  }}
                >
                  {`Passer à ${plan.name}`}
                </Button>
              )}
            </section>
          );
        })}
      </div>
      <p className="text-caption text-fg-subtle">Prix hors taxes. La TVA est calculée au paiement par Stripe d’après l’adresse de facturation. Revenir à Gratuit ne supprime ni ne masque aucune donnée.</p>
      <ActionDialog
        open={target !== null}
        onOpenChange={(open) => {
          if (!open) setTarget(null);
        }}
        title={target ? `Passer à la formule ${target.name} ?` : "Changer de formule"}
        description="Le changement prend effet immédiatement. Stripe facture ou crédite le prorata de la période en cours sur votre moyen de paiement."
        confirmLabel={target ? `Passer à ${target.name}` : "Confirmer"}
        loading={change.isPending}
        error={action.error}
        onConfirm={() => {
          if (target) confirm(target);
        }}
      >
        {target ? (
          <SummaryLines
            lines={[
              { label: "Formule", value: target.name },
              { label: "Périodicité", value: interval === "year" ? "Annuelle" : "Mensuelle" },
              { label: "Montant", value: priceLabel(interval === "year" ? target.yearly : target.monthly, currency, interval) },
            ]}
          />
        ) : null}
      </ActionDialog>
    </Card>
  );
}
