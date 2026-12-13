import type { ApiClient } from "@eguardimmo/api";
import type { z } from "zod";
import { UnexpectedBillingResponseError } from "./errors";
import { accountSubscriptionSchema, billingInvoicesSchema, billingPlansSchema, checkoutSchema, portalSchema, usageSchema } from "./schemas";
import type { PlanChoice } from "./schemas";

function parse<S extends z.ZodType>(schema: S, payload: unknown): z.output<S> {
  const parsed = schema.safeParse(payload);
  if (!parsed.success) throw new UnexpectedBillingResponseError();
  return parsed.data;
}

const base = (organizationId: string): string => `/api/v1/org/${encodeURIComponent(organizationId)}/subscription`;

export const billingRequests = {
  subscription: async (client: ApiClient, organizationId: string) => parse(accountSubscriptionSchema, await client.get(base(organizationId))),
  plans: async (client: ApiClient, organizationId: string) => parse(billingPlansSchema, await client.get(`${base(organizationId)}/plans`)),
  invoices: async (client: ApiClient, organizationId: string) => parse(billingInvoicesSchema, await client.get(`${base(organizationId)}/invoices`)),
  usage: async (client: ApiClient, organizationId: string) => parse(usageSchema, await client.get(`${base(organizationId)}/usage`)),
  checkout: async (client: ApiClient, organizationId: string, choice: PlanChoice) =>
    parse(checkoutSchema, await client.post(`${base(organizationId)}/checkout`, { plan: choice.plan, interval: choice.interval })),
  change: async (client: ApiClient, organizationId: string, choice: PlanChoice) =>
    parse(accountSubscriptionSchema, await client.post(`${base(organizationId)}/change`, { plan: choice.plan, interval: choice.interval })),
  cancel: async (client: ApiClient, organizationId: string) => parse(accountSubscriptionSchema, await client.post(`${base(organizationId)}/cancel`)),
  resume: async (client: ApiClient, organizationId: string) => parse(accountSubscriptionSchema, await client.post(`${base(organizationId)}/resume`)),
  portal: async (client: ApiClient, organizationId: string) => parse(portalSchema, await client.post(`${base(organizationId)}/portal`)),
};
