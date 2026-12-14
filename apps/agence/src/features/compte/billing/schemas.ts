import { CURRENCIES } from "@eguardimmo/api";
import { z } from "zod";

const moneySchema = z.object({ amount: z.number().int().nonnegative(), currency: z.enum(CURRENCIES) });
const httpsUrl = z.string().refine((value) => value.startsWith("https://"));

export const intervalSchema = z.enum(["month", "year"]);
export type Interval = z.infer<typeof intervalSchema>;

export const subscriptionStatusSchema = z.enum(["trialing", "free", "active", "past_due", "cancelling", "ended"]);
export type SubscriptionStatus = z.infer<typeof subscriptionStatusSchema>;

export const accountSubscriptionSchema = z
  .object({
    data: z.object({
      plan: z.object({ code: z.string(), name: z.string() }),
      status: subscriptionStatusSchema,
      trial_ends_at: z.string().nullable(),
      current_period_start: z.string().nullish(),
      current_period_end: z.string().nullable(),
      currency: z.enum(CURRENCIES),
      billing_interval: intervalSchema.nullable(),
      cancel_at_period_end: z.boolean(),
      paid: z.boolean(),
    }),
  })
  .transform(({ data }) => ({
    planCode: data.plan.code,
    planName: data.plan.name,
    status: data.status,
    trialEndsAt: data.trial_ends_at,
    periodStart: data.current_period_start ?? null,
    periodEnd: data.current_period_end,
    currency: data.currency,
    interval: data.billing_interval,
    cancelAtPeriodEnd: data.cancel_at_period_end,
    paid: data.paid,
  }));
export type AccountSubscription = z.output<typeof accountSubscriptionSchema>;

const entitlementSchema = z.object({ feature: z.string(), enabled: z.boolean(), limit: z.number().int().nullable() });
export type Entitlement = z.infer<typeof entitlementSchema>;

export const billingPlansSchema = z
  .object({
    data: z.array(
      z.object({
        code: z.string(),
        name: z.string(),
        monthly: moneySchema.nullable(),
        yearly: moneySchema.nullable(),
        tax_behavior: z.literal("exclusive"),
        entitlements: z.array(entitlementSchema),
      }),
    ),
    meta: z.object({ currency: z.enum(CURRENCIES), online_payment: z.boolean() }),
  })
  .transform(({ data, meta }) => ({
    currency: meta.currency,
    onlinePayment: meta.online_payment,
    plans: data.map((plan) => ({
      code: plan.code,
      name: plan.name,
      monthly: plan.monthly?.amount ?? 0,
      yearly: plan.yearly?.amount ?? 0,
      entitlements: plan.entitlements,
    })),
  }));
export type BillingPlans = z.output<typeof billingPlansSchema>;
export type BillingPlan = BillingPlans["plans"][number];

export const billingInvoicesSchema = z
  .object({
    data: z.array(
      z.object({
        id: z.string(),
        number: z.string().nullable(),
        issued_at: z.string(),
        total: moneySchema,
        tax: moneySchema,
        status: z.string(),
        pdf_url: httpsUrl.nullable(),
        hosted_url: httpsUrl.nullable(),
      }),
    ),
  })
  .transform(({ data }) =>
    data.map((invoice) => ({
      id: invoice.id,
      number: invoice.number,
      issuedAt: invoice.issued_at,
      total: invoice.total,
      tax: invoice.tax,
      status: invoice.status,
      pdfUrl: invoice.pdf_url,
      hostedUrl: invoice.hosted_url,
    })),
  );
export type BillingInvoice = z.output<typeof billingInvoicesSchema>[number];

export const checkoutSchema = z
  .object({ data: z.object({ provider: z.literal("stripe"), publishable_key: z.string().startsWith("pk_"), client_secret: z.string().min(1) }) })
  .transform(({ data }) => ({ publishableKey: data.publishable_key, clientSecret: data.client_secret }));
export type Checkout = z.output<typeof checkoutSchema>;

export const portalSchema = z.object({ data: z.object({ url: httpsUrl }) }).transform(({ data }) => data.url);

export interface PlanChoice {
  plan: string;
  interval: Interval;
}

export const usageSchema = z
  .object({
    data: z.array(z.object({ feature: z.string(), used: z.number().int().nonnegative(), limit: z.number().int().nonnegative().nullable(), unit: z.enum(["count", "megabytes"]) })),
  })
  .transform(({ data }) => data);
export type UsageLine = z.output<typeof usageSchema>[number];
