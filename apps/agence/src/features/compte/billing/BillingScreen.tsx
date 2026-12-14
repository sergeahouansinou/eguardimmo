"use client";

import { createConfirmProof, useTwoFactorProof } from "@eguardimmo/gestion";
import type { ApiClient } from "@eguardimmo/api";
import { useOrganizationSession } from "@eguardimmo/shell";
import { useCallback, useState } from "react";
import { QueryState } from "@/components/ui/QueryState";
import { SettingsPage, useNotify } from "@/features/kit";
import { BillingDetailsCard } from "./BillingDetailsCard";
import { CheckoutDialog } from "./CheckoutDialog";
import { CurrentPlanCard } from "./CurrentPlanCard";
import { billingErrorMessage } from "./errors";
import { InvoicesCard, PaymentMethodCard } from "./PaymentAndInvoicesCards";
import { PlanChoiceCard } from "./PlanChoiceCard";
import { PlanPickerDialog } from "./PlanPickerDialog";
import { UsageCard } from "./UsageCard";
import {
  useAccountSubscription,
  useBillingContext,
  useBillingInvoices,
  useBillingPlans,
  useBillingUsage,
  useCancelSubscription,
  useChangeSubscriptionPlan,
  useOpenPortal,
  useRefreshBilling,
  useResumeSubscription,
  useStartCheckout,
} from "./queries";
import type { AccountSubscription, BillingPlan, BillingPlans, Checkout, Interval, PlanChoice } from "./schemas";

const unavailableProof = () => Promise.reject(new Error("Aucune organisation sélectionnée."));

interface BillingContentProps {
  client: ApiClient | null;
  canManage: boolean;
  subscription: AccountSubscription;
  catalog: BillingPlans;
  navigate: (url: string) => void;
}

function BillingContent({ client, canManage, subscription, catalog, navigate }: BillingContentProps) {
  const notify = useNotify();
  const organizationName = useOrganizationSession()?.organization.name;
  const proof = useTwoFactorProof(client ? createConfirmProof(client) : unavailableProof);
  const refresh = useRefreshBilling();
  const invoices = useBillingInvoices(canManage);
  const usage = useBillingUsage();
  const start = useStartCheckout();
  const change = useChangeSubscriptionPlan();
  const cancel = useCancelSubscription();
  const resume = useResumeSubscription();
  const portal = useOpenPortal();
  const [picking, setPicking] = useState(false);
  const [leaving, setLeaving] = useState(false);
  const [checkout, setCheckout] = useState<{ plan: BillingPlan; interval: Interval; session: Checkout | null; error: string | null } | null>(null);

  const openCheckout = (choice: PlanChoice, plan: BillingPlan) => {
    setPicking(false);
    setCheckout({ plan, interval: choice.interval, session: null, error: null });
    start.mutate(choice, {
      onSuccess: (session) => {
        setCheckout({ plan, interval: choice.interval, session, error: null });
      },
      onError: (failure) => {
        if (proof.intercept(failure, () => { openCheckout(choice, plan); }, () => { setCheckout(null); })) return;
        setCheckout({ plan, interval: choice.interval, session: null, error: billingErrorMessage(failure) });
      },
    });
  };

  const completed = useCallback(() => {
    setCheckout(null);
    notify.success("Paiement reçu", "La formule s’active dès que Stripe confirme le paiement, en général en quelques secondes.");
    void refresh();
  }, [notify, refresh]);

  return (
    <SettingsPage currentHref="/compte/abonnement" subtitle="Votre formule, son paiement par Stripe et vos factures eGuardImmo.">
      <div className="grid min-w-0 items-start gap-3 lg:grid-cols-[minmax(0,1fr)_18.75rem]">
        <div className="flex min-w-0 flex-col gap-3">
          <CurrentPlanCard subscription={subscription} catalog={catalog} canManage={canManage} confirming={leaving} onConfirmingChange={setLeaving} cancel={cancel} resume={resume} guard={proof.intercept} onChangePlan={() => { setPicking(true); }} />
          <PlanChoiceCard subscription={subscription} catalog={catalog} canManage={canManage} change={change} guard={proof.intercept} onCheckout={openCheckout} onDowngrade={() => { setLeaving(true); }} />
          {canManage ? (
            <>
              {subscription.paid || subscription.status === "past_due" ? <PaymentMethodCard portal={portal} guard={proof.intercept} navigate={navigate} /> : null}
              {organizationName === undefined ? null : <BillingDetailsCard organizationName={organizationName} portal={portal} guard={proof.intercept} navigate={navigate} />}
            </>
          ) : null}
        </div>
        <aside className="flex min-w-0 flex-col gap-3">
          <UsageCard usage={usage} />
          {canManage ? <InvoicesCard invoices={invoices} /> : null}
        </aside>
      </div>
      <PlanPickerDialog open={picking} onClose={() => { setPicking(false); }} subscription={subscription} organizationName={organizationName} catalog={catalog} change={change} guard={proof.intercept} usage={usage.data ?? []} onCheckout={openCheckout} />
      {checkout ? (
        <CheckoutDialog
          title={`Payer la formule ${checkout.plan.name}`}
          plan={checkout.plan}
          interval={checkout.interval}
          currency={catalog.currency}
          organizationName={organizationName}
          checkout={checkout.session}
          error={checkout.error}
          onClose={() => {
            setCheckout(null);
            void refresh();
          }}
          onBack={() => {
            setCheckout(null);
            setPicking(true);
          }}
          onComplete={completed}
        />
      ) : null}
      {proof.dialog}
    </SettingsPage>
  );
}

const leavePage = (url: string): void => {
  window.location.assign(url);
};

export function BillingScreen({ navigate = leavePage }: { navigate?: (url: string) => void }) {
  const { client, canManage } = useBillingContext();
  const subscription = useAccountSubscription();
  const plans = useBillingPlans();
  return (
    <QueryState query={subscription} label="L’abonnement">
      {(current) => (
        <QueryState query={plans} label="Les formules">
          {(catalog) => <BillingContent client={client} canManage={canManage} subscription={current} catalog={catalog} navigate={navigate} />}
        </QueryState>
      )}
    </QueryState>
  );
}
