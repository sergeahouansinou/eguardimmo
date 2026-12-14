import type { SavedViewFilters } from '@eguardimmo/shell';
import { z } from 'zod';
import { PAYOUT_STATES } from './schemas';

export const PAYOUT_TABS = ['to_pay', 'history', 'blocked'] as const;
export type PayoutTab = (typeof PAYOUT_TABS)[number];

const schema = z.object({
  tab: z.enum(PAYOUT_TABS).catch('to_pay'),
  month: z.string().regex(/^(\d{4}-(0[1-9]|1[0-2]))?$/).catch(''),
  q: z.string().max(100).catch(''),
  field: z.enum(['all', 'mandant', 'account', 'reference']).catch('all'),
  state: z.enum(['', ...PAYOUT_STATES]).catch(''),
  mandant: z.union([z.literal(''), z.guid()]).catch(''),
  amount: z.enum(['', 'positive', 'none']).catch(''),
  reversible: z.enum(['', 'yes', 'no']).catch(''),
});

export type PayoutViewFilters = z.infer<typeof schema>;

export const readPayoutFilters = (saved: SavedViewFilters): PayoutViewFilters => schema.parse(saved);
