import { z } from 'zod';
import { CURRENCIES } from '../../../format/money';
import { APPROVAL_STATUSES, PRIORITIES, QUOTE_KINDS, QUOTE_STATUSES, RESPONSIBILITIES } from '../model';

const id = z.guid();
const day = z.iso.date();
const timestamp = z.iso.datetime({ offset: true });
const money = z.object({ amount: z.number().int(), currency: z.enum(CURRENCIES) });
const party = z.object({ id, name: z.string(), kind: z.string() });

export const quoteSubmissionSchema = z.object({
  data: z.object({
    quote: z.object({
      id,
      reference: z.string(),
      status: z.enum(QUOTE_STATUSES),
      kind: z.enum(QUOTE_KINDS),
      issued_on: day,
      valid_until: day.nullable(),
      message: z.string().nullable(),
      lock_version: z.number().int(),
      file_id: id.nullable(),
      lines: z.array(
        z.object({
          position: z.number().int(),
          label: z.string(),
          quantity_milli: z.number().int(),
          unit: z.string().nullable(),
          unit_price: money,
          net_amount: money,
          tax_rate_pcm: z.number().int(),
          gross_amount: money,
        }),
      ),
      total_net: money,
      total_tax: money,
      total_gross: money,
    }),
    supplier: party.nullable(),
    intervention: z.object({
      id,
      reference: z.string(),
      title: z.string(),
      priority: z.enum(PRIORITIES),
      status: z.string(),
      responsibility: z.enum(RESPONSIBILITIES),
      unit: z.object({ id, reference: z.string().nullable(), property_name: z.string().nullable() }).nullable(),
    }),
    mandate: z.object({ id, reference: z.string() }).nullable(),
    mandant: party.nullable(),
    ceiling: z.object({ amount: money.nullable(), committed_with_quote: money, exceeded_by: money.nullable(), requires_approval: z.boolean() }),
    approval: z.object({ id, status: z.enum(APPROVAL_STATUSES), requested_at: timestamp, decide_before: timestamp }).nullable(),
    response_deadline_hours: z.number().int(),
    next_payout_on: day.nullable(),
  }),
});

export type QuoteSubmission = z.infer<typeof quoteSubmissionSchema>['data'];
