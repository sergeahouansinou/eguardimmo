import { z } from 'zod';
import { currencySchema } from '../../../biens/schemas/common';

const id = z.guid();
const isoDate = z.iso.date();
const count = z.number().int().nonnegative();
const money = z.object({ amount: z.number().int(), currency: currencySchema });
const named = z.object({ id, display_name: z.string() });
const address = z.object({ line1: z.string(), line2: z.string().nullish(), postal_code: z.string(), city: z.string(), country: z.string() });

export const TENANT_STATES = ['up_to_date', 'unpaid', 'notice', 'upcoming', 'former', 'without_lease'] as const;

const leaseSchema = z.object({
  id,
  reference: z.string(),
  phase: z.enum(['draft', 'upcoming', 'running', 'notice', 'ended']),
  state: z.enum(['up_to_date', 'late', 'notice', 'upcoming', 'ended', 'draft']),
  letting: z.enum(['furnished', 'unfurnished']).nullable(),
  regime_key: z.string(),
  start_date: isoDate,
  end_date: isoDate.nullable(),
  departure_on: isoDate.nullable(),
  currency: currencySchema,
  is_archived: z.boolean(),
});

const unitSchema = z.object({
  id,
  reference: z.string(),
  property: z.object({ id, name: z.string() }),
  address,
  unit_type: z.object({ key: z.string(), semantic_key: z.string().nullable() }),
  surface_hundredths: z.number().int().nullable(),
  floor: z.number().int().nullable(),
});

const rentSchema = z.object({ rent: money, charges: money, vat: money, total: money, deposit: money.nullable() });

const rowShape = {
  id,
  display_name: z.string(),
  kind: z.enum(['person', 'company']),
  email: z.string().nullable(),
  phone: z.string().nullable(),
  is_archived: z.boolean(),
  since: isoDate.nullable(),
  state: z.enum(TENANT_STATES),
  lease: leaseSchema.nullable(),
  leases_count: count,
  unit: unitSchema.nullable(),
  mandant: named.nullable(),
  rent: rentSchema.nullable(),
  debt: z.object({ amount: money, oldest_due_date: isoDate, days_late: count, installments: count }).nullable(),
  follow_ups: z.array(z.enum(['payment_plan', 'procedure'])),
  last_payment: z.object({ received_on: isoDate, amount: money.nullable() }).nullable(),
  insurance: z.object({ state: z.enum(['covered', 'missing', 'expired', 'not_required']), until: isoDate.nullable() }).nullable(),
};

export const apiTenantRowSchema = z.object(rowShape);
export type TenantRow = z.infer<typeof apiTenantRowSchema>;

const option = z.object({ id, label: z.string() });

export const apiTenantPageSchema = z.object({
  data: z.array(apiTenantRowSchema),
  meta: z.object({ page: count, per_page: count, total: count, last_page: count, as_of: isoDate }),
  counts: z.object({ all: count, debt: count, notice: count, without_insurance: count, former: count, without_lease: count, to_follow: count }),
  kpis: z.object({
    tenants: z.object({ total: count, leases: count, notice: count }),
    debt: z.object({ amount: money, tenants: count, oldest_days: count.nullable() }),
    punctuality: z.object({ since: isoDate, on_time: count, total: count, percent: count.nullable() }),
    without_insurance: count,
  }),
  facets: z.object({
    mandants: z.array(option),
    properties: z.array(option),
    debt: z.object({
      situation: z.object({ in_debt: count, over_one_rent: count, over_three_rents: count }),
      age: z.object({ '0_30': count, '31_60': count, '61_90': count, over_90: count }),
      follow_up: z.object({ payment_plan: count, procedure: count }),
    }),
  }),
});
export type TenantPage = z.infer<typeof apiTenantPageSchema>;

export const apiTenantDetailSchema = z.object({
  data: z.object({
    ...rowShape,
    address: address.partial().nullable(),
    portal_active: z.boolean(),
    iban_last4: z.string().nullable(),
    punctuality: z.object({ on_time: count, total: count, percent: count.nullable() }),
    installments: z.object({ total: count, paid: count, unpaid: count, settled_on: z.record(z.string(), isoDate) }).nullable(),
    leases: z.array(leaseSchema.extend({ unit: unitSchema.nullable(), rent: rentSchema.nullable(), guarantors: z.array(named) })),
    counts: z.object({ leases: count, documents: count, messages: count }),
  }),
});
export type TenantDetail = z.infer<typeof apiTenantDetailSchema>['data'];
export type TenantLease = TenantDetail['leases'][number];

export const apiTenantThreadsSchema = z.object({
  data: z.array(
    z.object({
      id,
      subject: z.string().nullable(),
      status: z.string(),
      party: z.object({ id: z.guid().nullable(), name: z.string().nullable() }),
      preview: z.string(),
      last_message_at: z.string(),
      last_author_name: z.string().nullable(),
      awaiting_reply: z.boolean(),
      unread: z.boolean(),
    }),
  ),
});
export type TenantThread = z.infer<typeof apiTenantThreadsSchema>['data'][number];
