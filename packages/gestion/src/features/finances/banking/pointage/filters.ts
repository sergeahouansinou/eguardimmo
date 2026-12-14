import { z } from 'zod';
import type { Currency } from '../../../../format/money';
import { DIRECTIONS } from '../model';
import type { LineQuery, LineState } from '../model';
import { parseMinor } from '../money';

const text = z.string().max(100).catch('');
const day = z.string().regex(/^(\d{4}-\d{2}-\d{2})?$/).catch('');

const schema = z.object({
  account: text,
  state: z.enum(['unmatched', 'matched', 'ignored']).catch('unmatched'),
  q: text,
  direction: z.enum(['', ...DIRECTIONS]).catch(''),
  from: day,
  to: day,
  amountMin: text,
  amountMax: text,
  suggested: z.boolean().catch(false),
});

export type PointageFilters = z.output<typeof schema>;

export const readPointageFilters = (raw: unknown): PointageFilters => schema.parse(raw);

function bound(value: string, currency: Currency | undefined): number | undefined {
  if (value.trim() === '' || currency === undefined) return undefined;
  const minor = parseMinor(value, currency);
  return minor === null || minor < 1 ? undefined : minor;
}

export function pointageQuery(filters: PointageFilters, options: { currency: Currency | undefined; search: string; cursor: string | null; perPage: number; state?: LineState }): LineQuery {
  const q = options.search.trim();
  const amountMin = bound(filters.amountMin, options.currency);
  const amountMax = bound(filters.amountMax, options.currency);
  return {
    accountId: filters.account,
    state: options.state ?? filters.state,
    cursor: options.cursor,
    direction: filters.direction === '' ? null : filters.direction,
    from: filters.from === '' ? null : filters.from,
    to: filters.to === '' ? null : filters.to,
    ...(q === '' ? {} : { q }),
    ...(amountMin === undefined ? {} : { amountMin }),
    ...(amountMax === undefined ? {} : { amountMax }),
    ...(filters.suggested && filters.state === 'unmatched' ? { suggested: true } : {}),
    includeBook: true,
    perPage: options.perPage,
  };
}
