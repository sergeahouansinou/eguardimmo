import { z } from 'zod';
import { CURRENCIES } from '../../../format/money';
import { ACTIVITY_TYPES, ACTOR_KINDS } from '../model';

const id = z.guid();
const timestamp = z.iso.datetime({ offset: true });

const actor = z.object({ kind: z.enum(ACTOR_KINDS), id: z.string().nullable(), name: z.string().nullable(), active: z.boolean().nullable() });
const subject = z.object({ type: z.string().min(1), id: z.string().min(1), label: z.string().nullish() }).nullable();

const scalar = z.union([z.string(), z.number(), z.boolean()]).nullish();
const summary = z.object({
  method: scalar,
  rows: scalar,
  from: scalar,
  to: scalar,
  count: scalar,
  kind: scalar,
  type: scalar,
  role: z.object({ old: z.string().nullable(), new: z.string().nullable() }).optional(),
  amount: z.object({ amount: z.number().int(), currency: z.enum(CURRENCIES) }).optional(),
});

const entryBase = {
  id,
  occurred_at: timestamp,
  type: z.enum(ACTIVITY_TYPES),
  label: z.string(),
  actor,
  subject,
};

export const apiEntryRow = z.object({ ...entryBase, action: z.string().nullish(), ip: z.string().nullish(), device: z.string().nullish(), summary: summary.nullish() });

const count = z.number().int().nonnegative();

export const apiEntryPage = z.object({
  data: z.array(apiEntryRow),
  meta: z.object({
    has_more: z.boolean(),
    next_cursor: z.string().nullable(),
    total: count.optional(),
    counts: z.object({ all: count, money: count, rights: count, documents: count }).optional(),
  }),
});

export const apiEntryDetail = z.object({
  data: z.object({
    ...entryBase,
    action: z.string(),
    ip: z.string().nullable(),
    device: z.string().nullable(),
    reference: z.string().nullable(),
    changes: z.record(z.string(), z.object({ old: z.unknown(), new: z.unknown() })),
    metadata: z.record(z.string(), z.union([z.string(), z.number(), z.boolean(), z.null()])),
  }),
});

export type ApiEntryRow = z.infer<typeof apiEntryRow>;
export type ApiEntryDetail = z.infer<typeof apiEntryDetail>['data'];
