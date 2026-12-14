import { z } from 'zod';
import { CURRENCIES } from '../../../format/money';
import { SUMMARY_STATUSES } from '../model';

const id = z.guid();
const money = z.object({ amount: z.number().int(), currency: z.enum(CURRENCIES) });
const count = z.number().int();

const row = z.object({
  mandant: z.object({ id, name: z.string().nullable() }),
  statement: z.object({ id, status: z.enum(SUMMARY_STATUSES), lock_version: z.number().int().positive() }).nullable(),
  gross: money.nullable(),
  deductible: money.nullable(),
  net: money.nullable(),
  regime: z.literal('real_2044').nullable(),
  micro_eligible: z.boolean().nullable(),
  warnings_count: count,
  state: z.enum(['to_generate', 'to_check', 'ready', 'sent', 'unsupported']),
});

export const mandantOverviewSchema = z.object({
  data: z.array(row),
  meta: z.object({
    page: count,
    per_page: count,
    total: count,
    last_page: count,
    as_of: z.iso.date(),
    year: count,
    years: z.array(count),
    tabs: z.object({ all: count, to_check: count, sent: count }),
    kpis: z.object({
      gross: z.object({ amount: money, mandants: count }),
      deductible: z.object({ amount: money }),
      ready: z.object({ count }),
      to_check: z.object({ count, warnings: count }),
      to_generate: z.object({ count }),
    }),
  }),
});

export type MandantOverview = z.infer<typeof mandantOverviewSchema>;
export type MandantOverviewRow = MandantOverview['data'][number];
export type MandantOverviewQuery = Record<string, string | number | undefined>;
