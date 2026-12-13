"use client";

import { ApiError } from "@eguardimmo/api";
import { useOrganizationSession } from "@eguardimmo/shell";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { billingRequests } from "./requests";
import type { PlanChoice } from "./schemas";

const FINAL_STATUSES: readonly number[] = [401, 403, 404, 409, 422, 429];

function shouldRetry(failureCount: number, error: unknown): boolean {
  if (error instanceof ApiError && FINAL_STATUSES.includes(error.status)) return false;
  return failureCount < 2;
}

export const billingKeys = {
  all: (organizationId: string | null) => ["billing", organizationId] as const,
  subscription: (organizationId: string | null) => ["billing", organizationId, "subscription"] as const,
  plans: (organizationId: string | null) => ["billing", organizationId, "plans"] as const,
  invoices: (organizationId: string | null) => ["billing", organizationId, "invoices"] as const,
  usage: (organizationId: string | null) => ["billing", organizationId, "usage"] as const,
};

const MANAGERS: readonly string[] = ["owner", "admin"];

export function useBillingContext() {
  const session = useOrganizationSession();
  const organizationId = session?.organization.organization ?? null;
  return {
    client: session?.client ?? null,
    organizationId,
    canManage: session !== null && MANAGERS.includes(session.organization.role),
  };
}

function required<T>(value: T | null): T {
  if (value === null) throw new Error("Aucune organisation sélectionnée.");
  return value;
}

export function useAccountSubscription() {
  const { client, organizationId } = useBillingContext();
  return useQuery({
    queryKey: billingKeys.subscription(organizationId),
    queryFn: () => billingRequests.subscription(required(client), required(organizationId)),
    enabled: client !== null && organizationId !== null,
    retry: shouldRetry,
  });
}

export function useBillingPlans() {
  const { client, organizationId } = useBillingContext();
  return useQuery({
    queryKey: billingKeys.plans(organizationId),
    queryFn: () => billingRequests.plans(required(client), required(organizationId)),
    enabled: client !== null && organizationId !== null,
    retry: shouldRetry,
  });
}

export function useBillingInvoices(enabled: boolean) {
  const { client, organizationId } = useBillingContext();
  return useQuery({
    queryKey: billingKeys.invoices(organizationId),
    queryFn: () => billingRequests.invoices(required(client), required(organizationId)),
    enabled: enabled && client !== null && organizationId !== null,
    retry: shouldRetry,
  });
}

export function useBillingUsage() {
  const { client, organizationId } = useBillingContext();
  return useQuery({
    queryKey: billingKeys.usage(organizationId),
    queryFn: () => billingRequests.usage(required(client), required(organizationId)),
    enabled: client !== null && organizationId !== null,
    retry: shouldRetry,
  });
}

export function useStartCheckout() {
  const { client, organizationId } = useBillingContext();
  return useMutation({
    gcTime: 0,
    mutationFn: (choice: PlanChoice) => billingRequests.checkout(required(client), required(organizationId), choice),
  });
}

function useSubscriptionWrite<V>(write: (client: NonNullable<ReturnType<typeof useBillingContext>["client"]>, organizationId: string, input: V) => ReturnType<typeof billingRequests.cancel>) {
  const { client, organizationId } = useBillingContext();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (input: V) => write(required(client), required(organizationId), input),
    onSuccess: (subscription) => {
      queryClient.setQueryData(billingKeys.subscription(organizationId), subscription);
      return queryClient.invalidateQueries({ queryKey: billingKeys.invoices(organizationId) });
    },
  });
}

export const useChangeSubscriptionPlan = () => useSubscriptionWrite((client, id, choice: PlanChoice) => billingRequests.change(client, id, choice));
export const useCancelSubscription = () => useSubscriptionWrite<undefined>((client, id) => billingRequests.cancel(client, id));
export const useResumeSubscription = () => useSubscriptionWrite<undefined>((client, id) => billingRequests.resume(client, id));

export function useOpenPortal() {
  const { client, organizationId } = useBillingContext();
  return useMutation({ gcTime: 0, mutationFn: () => billingRequests.portal(required(client), required(organizationId)) });
}

export function useRefreshBilling() {
  const { organizationId } = useBillingContext();
  const queryClient = useQueryClient();
  return () => queryClient.invalidateQueries({ queryKey: billingKeys.all(organizationId) });
}
