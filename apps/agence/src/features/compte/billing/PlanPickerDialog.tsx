"use client";

import type { Currency } from "@eguardimmo/api";
import { Alert, Badge, Button, Dialog, DialogClose, DialogContent, SegmentedControl, cx } from "@eguardimmo/ui";
import { useState } from "react";
import { DialogBody, DialogFooter } from "@/features/kit";
import { BillingSteps } from "./BillingSteps";
import { coverageSentence, monthlyEquivalent, offeredMonths, planFeatures, priceLabel } from "./format";
import { usePlanChangeAction } from "./planChange";
import type { useChangeSubscriptionPlan } from "./queries";
import type { AccountSubscription, BillingPlan, BillingPlans, Interval, PlanChoice } from "./schemas";

const RECOMMENDED = "gold";

interface PlanPickerDialogProps {
  open: boolean;
  onClose: () => void;
  subscription: AccountSubscription;
  organizationName: string | undefined;
  catalog: BillingPlans;
  change: ReturnType<typeof useChangeSubscriptionPlan>;
  guard: (error: unknown, replay: () => void) => boolean;
  usage: readonly { feature: string; used: number }[];
  onCheckout: (choice: PlanChoice, plan: BillingPlan) => void;
}

function isCurrent(plan: BillingPlan, subscription: AccountSubscription, interval: Interval): boolean {
  if (plan.code !== subscription.planCode) return false;
  return subscription.paid ? subscription.interval === interval : plan.monthly === 0;
}

export function PlanPickerDialog({ open, onClose, subscription, organizationName, catalog, change, guard, usage, onCheckout }: PlanPickerDialogProps) {
  const [interval, setInterval] = useState<Interval>(subscription.interval ?? "year");
  const [selected, setSelected] = useState<string | null>(RECOMMENDED);
  const action = usePlanChangeAction(change, guard);
  const currency: Currency = catalog.currency;
  const offered = Math.max(0, ...catalog.plans.map(offeredMonths));
  const plan = catalog.plans.find((item) => item.code === selected && !isCurrent(item, subscription, interval));
  const paid = subscription.paid;
  const coverage = coverageSentence(catalog, subscription.planCode, usage);

  const proceed = () => {
    if (!plan) return;
    const choice = { plan: plan.code, interval };
    if (paid) action.run(choice, onClose);
    else onCheckout(choice, plan);
  };

  return (
    <Dialog open={open} onOpenChange={(next) => { if (!next) onClose(); }}>
      <DialogContent title="Changer de formule" description={[`Formule actuelle : ${subscription.planName}`, organizationName].filter(Boolean).join(" · ")} className="max-w-4xl">
        <DialogBody>
          <div className="flex flex-wrap items-center justify-between gap-2">
            <BillingSteps current={1} />
            <SegmentedControl
              label="Périodicité"
              options={[{ value: "month", label: "Mensuel" }, { value: "year", label: offered > 0 ? `Annuel, ${String(offered)} mois offerts` : "Annuel" }]}
              value={interval}
              onValueChange={(value) => { setInterval(value === "year" ? "year" : "month"); }}
            />
          </div>
          {coverage ? <p className="rounded-md border border-line bg-page p-3 text-body text-fg-muted">{coverage}</p> : null}
          <div role="radiogroup" aria-label="Formules" className="grid gap-3 sm:grid-cols-3">
            {catalog.plans.map((item) => {
              const current = isCurrent(item, subscription, interval);
              const free = item.monthly === 0;
              const chosen = !current && item.code === selected;
              const amount = interval === "year" ? item.yearly : item.monthly;
              return (
                <button
                  key={item.code}
                  type="button"
                  role="radio"
                  aria-checked={chosen}
                  aria-label={`Formule ${item.name}`}
                  disabled={current}
                  onClick={() => { setSelected(item.code); action.reset(); }}
                  className={cx("flex min-w-0 flex-col gap-2 rounded-md border p-3 text-left", chosen ? "border-action bg-action-subtle" : "border-line", current ? "cursor-default opacity-90" : "")}
                >
                  <span className="flex flex-wrap items-center justify-between gap-1">
                    <span className="text-body-strong text-fg">{item.name}</span>
                    {current ? <Badge tone="info">Votre formule</Badge> : item.code === RECOMMENDED ? <Badge tone="success">Recommandé</Badge> : null}
                  </span>
                  <span className="text-block-title text-fg">{priceLabel(amount, currency, interval)}</span>
                  {free ? <span className="text-caption text-fg-subtle">Sans engagement</span> : null}
                  {!free && interval === "year" ? <span className="text-caption text-fg-subtle">{monthlyEquivalent(item, currency)}</span> : null}
                  <ul className="flex flex-1 list-disc flex-col gap-0.5 pl-4 text-body text-fg-muted">
                    {planFeatures(item.entitlements, "detail").map((feature) => (
                      <li key={feature}>{feature}</li>
                    ))}
                  </ul>
                  <span className="text-caption text-fg-muted">{current ? "Formule actuelle" : chosen ? `${item.name} sélectionné` : free ? " " : `Choisir ${item.name}`}</span>
                </button>
              );
            })}
          </div>
          {action.error ? <Alert tone="danger">{action.error}</Alert> : null}
          <p className="text-caption text-fg-subtle">Prix HT, TVA ajoutée au paiement. Résiliable à tout moment : retour à Gratuit, sans perte de données.</p>
        </DialogBody>
        <DialogFooter>
          <DialogClose asChild>
            <Button variant="secondary">Annuler</Button>
          </DialogClose>
          <Button disabled={!plan || plan.monthly === 0 || !catalog.onlinePayment} loading={change.isPending} onClick={proceed} data-autofocus>
            {paid ? "Confirmer le changement" : "Continuer vers le paiement"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
