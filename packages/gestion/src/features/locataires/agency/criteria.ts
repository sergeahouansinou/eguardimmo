import type { Query } from '@eguardimmo/api';
import { z } from 'zod';
import { parseAmount } from '../../../format/money';
import type { Currency } from '../../../format/money';
import { TENANT_STATES } from './api/schemas';

export const TENANT_VIEWS = ['all', 'debt', 'notice', 'without_insurance', 'former', 'without_lease', 'to_follow'] as const;
export type TenantView = (typeof TENANT_VIEWS)[number];
export const SEARCH_IN = ['all', 'name', 'email', 'phone', 'property'] as const;
export type SearchIn = (typeof SEARCH_IN)[number];
export const DEBT_LEVELS = ['in_debt', 'over_one_rent', 'over_three_rents'] as const;
export const DEBT_AGES = ['0_30', '31_60', '61_90', 'over_90'] as const;
export type DebtAge = (typeof DEBT_AGES)[number];
export const FOLLOW_UPS = ['payment_plan', 'procedure'] as const;
export const SORT_KEYS = ['name', 'since', 'unit', 'mandant', 'rent', 'debt', 'paid_on'] as const;
export type SortKey = (typeof SORT_KEYS)[number];
export const LETTINGS = ['furnished', 'unfurnished'] as const;
export const TENANT_KINDS = ['person', 'company'] as const;

const criteriaShape = {
  view: z.enum(TENANT_VIEWS),
  search: z.string().max(100),
  searchIn: z.enum(SEARCH_IN),
  property: z.guid().nullable(),
  letting: z.enum(LETTINGS).nullable(),
  mandant: z.guid().nullable(),
  situation: z.enum(TENANT_STATES).nullable(),
  debt: z.enum(DEBT_LEVELS).nullable(),
  amountMin: z.string().max(12),
  amountMax: z.string().max(12),
  age: z.enum(DEBT_AGES).nullable(),
  followUp: z.enum(FOLLOW_UPS).nullable(),
  sinceFrom: z.union([z.literal(''), z.iso.date()]),
  sinceTo: z.union([z.literal(''), z.iso.date()]),
  kind: z.enum(TENANT_KINDS).nullable(),
  sortKey: z.enum(SORT_KEYS),
  sortDirection: z.enum(['asc', 'desc']),
};

export type TenantCriteria = z.infer<z.ZodObject<typeof criteriaShape>>;

export const DEFAULT_CRITERIA: TenantCriteria = {
  view: 'all',
  search: '',
  searchIn: 'all',
  property: null,
  letting: null,
  mandant: null,
  situation: null,
  debt: null,
  amountMin: '',
  amountMax: '',
  age: null,
  followUp: null,
  sinceFrom: '',
  sinceTo: '',
  kind: null,
  sortKey: 'name',
  sortDirection: 'asc',
};

export const FILTER_KEYS = ['search', 'searchIn', 'property', 'letting', 'mandant', 'situation', 'debt', 'amountMin', 'amountMax', 'age', 'followUp', 'sinceFrom', 'sinceTo', 'kind'] as const;

export function criteriaFromSaved(saved: Record<string, unknown>): TenantCriteria {
  const entries = Object.entries(criteriaShape).map(([key, schema]) => {
    const parsed = schema.safeParse(saved[key]);
    return [key, parsed.success ? parsed.data : DEFAULT_CRITERIA[key as keyof TenantCriteria]];
  });
  return z.object(criteriaShape).parse(Object.fromEntries(entries));
}

export function tenantsQuery(criteria: TenantCriteria, currency: Currency | undefined): Query {
  const amount = (text: string) => (!currency || text.trim() === '' ? undefined : (parseAmount(text, currency) ?? undefined));
  return {
    view: criteria.view,
    q: criteria.search.trim() || undefined,
    search_in: criteria.search.trim() ? criteria.searchIn : undefined,
    property: criteria.property,
    letting: criteria.letting,
    mandant: criteria.mandant,
    situation: criteria.situation,
    debt: criteria.debt,
    amount_min: amount(criteria.amountMin),
    amount_max: amount(criteria.amountMax),
    age: criteria.age,
    follow_up: criteria.followUp,
    since_from: criteria.sinceFrom || undefined,
    since_to: criteria.sinceTo || undefined,
    kind: criteria.kind,
    sort: criteria.sortKey,
    direction: criteria.sortDirection,
  };
}

export function hasFilters(criteria: TenantCriteria): boolean {
  return FILTER_KEYS.some((key) => key !== 'searchIn' && criteria[key] !== DEFAULT_CRITERIA[key]);
}
