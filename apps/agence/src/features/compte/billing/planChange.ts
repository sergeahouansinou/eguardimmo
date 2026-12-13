"use client";

import { useState } from "react";
import { useNotify } from "@/features/kit";
import { billingErrorMessage } from "./errors";
import type { useChangeSubscriptionPlan } from "./queries";
import type { PlanChoice } from "./schemas";

export function usePlanChangeAction(change: ReturnType<typeof useChangeSubscriptionPlan>, guard: (error: unknown, replay: () => void) => boolean) {
  const notify = useNotify();
  const [error, setError] = useState<string | null>(null);

  const run = (choice: PlanChoice, onDone: () => void) => {
    setError(null);
    change.mutate(choice, {
      onSuccess: (updated) => {
        onDone();
        notify.success(`Formule ${updated.planName} active`, "Le prorata est facturé immédiatement par Stripe.");
      },
      onError: (failure) => {
        if (guard(failure, () => { run(choice, onDone); })) return;
        setError(billingErrorMessage(failure));
      },
    });
  };

  return { run, error, reset: () => { setError(null); } };
}
