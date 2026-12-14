import { z } from 'zod';
import { CURRENCIES } from '../../../format/money';
import { mandantSchema } from '../../finances/ownerfunds/overview/schemas';

const id = z.guid();
const isoDate = z.iso.date();
const timestamp = z.iso.datetime({ offset: true });
const count = z.number().int().nonnegative();
const money = z.object({ amount: z.number().int(), currency: z.enum(CURRENCIES) });

export const BOARD_STATUSES = ['to_generate', 'draft', 'generated', 'published'] as const;

const row = z.object({
  mandant: mandantSchema,
  mandates: z.array(z.object({ id, reference: z.string() })),
  unit_count: count,
  status: z.enum(BOARD_STATUSES),
  report: z
    .object({ id, number: z.string().nullable(), lock_version: z.number().int(), scheduled_for: timestamp.nullable(), published_at: timestamp.nullable(), first_read_at: timestamp.nullable() })
    .nullable(),
  source: z.enum(['report', 'ledger']).nullable(),
  collected: money.nullable(),
  fees: money.nullable(),
  net: money.nullable(),
  receipts_count: count,
  last_sent: z.object({ published_at: timestamp, period_start: isoDate, period_end: isoDate }).nullable(),
});

export const apiReportsBoard = z.object({
  data: z.object({
    period: z.object({ from: isoDate, to: isoDate }),
    currency: z.enum(CURRENCIES),
    rows: z.array(row),
    totals: z.object({ unit_count: count, receipts_count: count, collected: money.nullable(), fees: money.nullable(), net: money.nullable() }),
    counts: z.object({ to_generate: count, draft: count, generated: count, published: count, sent_total: count }),
    kpis: z.object({
      last_send: z.object({ date: isoDate, reports: count, read: count, period_start: isoDate, period_end: isoDate }).nullable(),
      next_send: z.object({ date: isoDate, source: z.enum(['scheduled', 'payout_day']) }).nullable(),
    }),
  }),
});

export type ReportsBoard = z.infer<typeof apiReportsBoard>['data'];
export type BoardRow = ReportsBoard['rows'][number];
