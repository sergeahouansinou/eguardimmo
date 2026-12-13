"use client";

import { Alert, Button, Dialog, DialogContent, Spinner } from "@eguardimmo/ui";
import { EmbeddedCheckout, EmbeddedCheckoutProvider } from "@stripe/react-stripe-js";
import { loadStripe } from "@stripe/stripe-js";
import type { Stripe } from "@stripe/stripe-js";
import { useMemo } from "react";
import { DialogFooter, SummaryLines } from "@/features/kit";
import { formatMoney } from "@/features/shared/money";
import { BillingSteps } from "./BillingSteps";
import { intervalName } from "./format";
import type { BillingPlan, Checkout, Interval } from "./schemas";
import type { Currency } from "@eguardimmo/api";

const loaded = new Map<string, Promise<Stripe | null>>();

function stripeFor(publishableKey: string): Promise<Stripe | null> {
  const known = loaded.get(publishableKey);
  if (known) return known;
  const created = loadStripe(publishableKey);
  loaded.set(publishableKey, created);
  return created;
}

interface CheckoutDialogProps {
  title: string;
  plan: BillingPlan;
  interval: Interval;
  currency: Currency;
  organizationName: string | undefined;
  checkout: Checkout | null;
  error: string | null;
  onClose: () => void;
  onBack: () => void;
  onComplete: () => void;
}

export function CheckoutDialog({ title, plan, interval, currency, organizationName, checkout, error, onClose, onBack, onComplete }: CheckoutDialogProps) {
  const options = useMemo(
    () => (checkout ? { fetchClientSecret: () => Promise.resolve(checkout.clientSecret), onComplete } : null),
    [checkout, onComplete],
  );

  return (
    <Dialog
      open
      onOpenChange={(open) => {
        if (!open) onClose();
      }}
    >
      <DialogContent title={title} description="Activée dès la confirmation du paiement" className="max-w-2xl">
        <div className="max-h-[70vh] min-h-64 overflow-y-auto p-4">
          <div className="pb-3">
            <BillingSteps current={2} />
          </div>
          <div className="grid gap-4 md:grid-cols-[minmax(0,1fr)_15rem]">
            <div className="flex min-w-0 flex-col gap-3">
              {error ? <Alert tone="danger" title="Paiement indisponible">{error}</Alert> : null}
              {!error && (!checkout || !options) ? (
                <p role="status" className="flex items-center gap-2 text-body text-fg-muted">
                  <Spinner decorative />
                  Préparation du paiement…
                </p>
              ) : null}
              {!error && checkout && options ? (
                <EmbeddedCheckoutProvider stripe={stripeFor(checkout.publishableKey)} options={options}>
                  <EmbeddedCheckout />
                </EmbeddedCheckoutProvider>
              ) : null}
              <p className="text-caption text-fg-subtle">Paiement traité par Stripe (carte ou prélèvement SEPA). eGuardImmo ne voit ni ne conserve vos données de carte.</p>
            </div>
            <aside aria-label="Récapitulatif" className="flex min-w-0 flex-col gap-2 self-start rounded-md border border-line p-3">
              <h3 className="text-body-strong text-fg">Récapitulatif</h3>
              <SummaryLines lines={[{ label: `Formule ${plan.name}, ${intervalName(interval)}`, value: `${formatMoney(interval === "year" ? plan.yearly : plan.monthly, currency)} HT` }]} />
              <p className="text-caption text-fg-subtle">La TVA est ajoutée par Stripe d’après l’adresse de facturation, avant le paiement.</p>
              {organizationName ? (
                <p className="text-caption text-fg-subtle [overflow-wrap:anywhere]">
                  Facturé à <span className="text-fg">{organizationName}</span>
                </p>
              ) : null}
              <p className="text-caption text-fg-subtle">{`Renouvelée automatiquement ${interval === "year" ? "chaque année" : "chaque mois"}, résiliable à tout moment.`}</p>
            </aside>
          </div>
        </div>
        <DialogFooter>
          <Button variant="secondary" onClick={onBack}>
            Revenir aux formules
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
