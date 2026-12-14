import { z } from 'zod';
import { currencySchema } from '../../schemas/common';

const id = z.guid();
const isoDate = z.iso.date();
const count = z.number().int().nonnegative();
const named = z.object({ id, display_name: z.string() });

export const apiMoneySchema = z.object({ amount: z.number().int(), currency: currencySchema });
export type ApiMoney = z.infer<typeof apiMoneySchema>;

const unitSchema = z.object({
  id,
  reference: z.string(),
  property: z.object({ id, name: z.string() }),
  address: z.object({ line1: z.string(), postal_code: z.string(), city: z.string(), country: z.string() }),
  unit_type: z.object({ id, key: z.string(), label: z.string(), semantic_key: z.string().nullable() }),
  surface_hundredths: z.number().int().positive().nullable(),
  floor: z.number().int().nullable(),
  characteristics: z.record(z.string(), z.unknown()),
  cover_photo_id: id.nullable(),
  photo_count: count,
  is_archived: z.boolean(),
});

const feeSchema = z.object({
  kind: z.enum(['percentage', 'flat']),
  basis_points: z.number().int().nullable(),
  flat_amount: apiMoneySchema.nullable(),
  base: z.enum(['rent', 'rent_and_charges']).nullable(),
  tax_mode: z.enum(['excl_tax', 'incl_tax']),
});

export const apiPortfolioRowSchema = z.object({
  unit: unitSchema,
  occupancy: z.enum(['rented', 'notice', 'vacant']),
  state: z.enum(['debt', 'vacant', 'notice', 'up_to_date']),
  lease: z
    .object({
      id,
      reference: z.string(),
      letting: z.enum(['furnished', 'unfurnished']).nullable(),
      is_main_unit: z.boolean(),
      start_date: isoDate,
      end_date: isoDate.nullable(),
      departure_on: isoDate.nullable(),
    })
    .nullable(),
  tenants: z.array(named),
  mandate: z
    .object({
      id,
      reference: z.string(),
      status: z.string(),
      end_date: isoDate,
      to_renew: z.boolean(),
      mandant: named,
      fee: feeSchema,
    })
    .nullable(),
  rent: z.object({ rent: apiMoneySchema, charges: apiMoneySchema, vat: apiMoneySchema, total: apiMoneySchema, deposit: apiMoneySchema.nullable() }).nullable(),
  debt: z.object({ amount: apiMoneySchema, oldest_due_date: isoDate, days_late: count, installments: count }).nullable(),
});
export type PortfolioRow = z.infer<typeof apiPortfolioRowSchema>;

const choice = z.object({ id, label: z.string() });

export const apiPortfolioPageSchema = z.object({
  data: z.array(apiPortfolioRowSchema),
  meta: z.object({ page: count, per_page: count, total: count, last_page: count, as_of: isoDate }),
  counts: z.object({ all: count, debt: count, notice: count, vacant: count, mandate_renewal: count }),
  kpis: z.object({
    units: z.object({ total: count, rented: count, vacant: count, under_mandate: count, mandants: count }),
    month: z.object({
      month: z.string(),
      currency: currencySchema,
      rent_called: apiMoneySchema,
      rent_collected: apiMoneySchema,
      collection_rate_basis_points: z.number().int().nullable(),
    }),
    debt: z.object({ amount: apiMoneySchema, units: count }),
  }),
  facets: z.object({
    cities: z.array(z.string()),
    unit_types: z.array(choice),
    properties: z.array(choice),
    mandants: z.array(choice),
    tenants: z.array(choice),
  }),
});
export type PortfolioPage = z.infer<typeof apiPortfolioPageSchema>;

export const apiPortfolioUnitSchema = z.object({
  data: apiPortfolioRowSchema.extend({
    month: z.object({ month: z.string(), collected: apiMoneySchema, last_payment_on: isoDate.nullable() }),
    deposit_held: apiMoneySchema.nullable(),
    counts: z.object({ payments: count, documents: count, interventions: count }),
  }),
});
export type PortfolioUnit = z.infer<typeof apiPortfolioUnitSchema>['data'];
