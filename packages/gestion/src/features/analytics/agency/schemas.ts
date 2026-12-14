import { z } from 'zod';
import { CURRENCIES } from '../../../format/money';

const id = z.guid();
const money = z.object({ amount: z.number().int(), currency: z.enum(CURRENCIES) });
const count = z.number().int().nonnegative();
const rate = z.number().int().nullable();

export const apiAgencyAnalytics = z.object({
  data: z.object({
    from: z.iso.date(),
    to: z.iso.date(),
    currency: z.enum(CURRENCIES),
    kpis: z.object({
      rent_collected: money,
      rent_collected_change_bp: rate,
      expenses: money,
      expense_ratio_bp: rate,
      collection_rate_bp: rate,
      outstanding: money,
      reletting: z.object({ average_days: z.number().int().nullable(), count }),
    }),
    months: z.array(z.object({ month: z.string().regex(/^\d{4}-\d{2}$/), rent_collected: money, expenses: money })),
    occupancy: z.object({ on: z.iso.date(), units: count, occupied: count, notice: count, vacant: count, rate_bp: rate }),
    mandants: z.array(z.object({ mandant_id: id, name: z.string().nullable(), unit_count: count, revenue: money, expenses: money, net: money })),
    facets: z.object({
      mandants: z.array(z.object({ id, name: z.string().nullable() })),
      properties: z.array(z.object({ id, name: z.string(), city: z.string() })),
    }),
  }),
});

export type AgencyAnalytics = z.infer<typeof apiAgencyAnalytics>['data'];
export type AgencyMandantRow = AgencyAnalytics['mandants'][number];

export interface AgencyAnalyticsQuery {
  from: string;
  to: string;
  mandant?: string;
  property?: string;
}
