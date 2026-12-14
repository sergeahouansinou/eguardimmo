import type { Query } from '@eguardimmo/api';
import type { SavedViewFilters } from '@eguardimmo/shell';
import { z } from 'zod';

export const PORTFOLIO_VIEWS = ['all', 'debt', 'notice', 'vacant', 'mandate_renewal'] as const;
export const SEARCH_FIELDS = ['all', 'unit', 'address', 'tenant', 'reference'] as const;
export const PORTFOLIO_SORTS = ['address', 'reference', 'letting', 'mandant', 'tenant', 'rent', 'debt', 'state'] as const;
export const PAGE_SIZES = [25, 50, 100] as const;
export const LAYOUTS = ['list', 'gallery'] as const;

export type PortfolioView = (typeof PORTFOLIO_VIEWS)[number];
export type PortfolioSort = (typeof PORTFOLIO_SORTS)[number];
export type PortfolioLayout = (typeof LAYOUTS)[number];

const text = z.string().max(100).catch('');
const identifier = z.union([z.guid(), z.literal('')]).catch('');

export const criteriaSchema = z.object({
  q: text,
  searchIn: z.enum(SEARCH_FIELDS).catch('all'),
  view: z.enum(PORTFOLIO_VIEWS).catch('all'),
  letting: z.enum(['', 'furnished', 'unfurnished']).catch(''),
  unitType: identifier,
  city: text,
  mandant: identifier,
  tenant: identifier,
  property: identifier,
  debt: z.enum(['', '1', '0']).catch(''),
  sort: z.enum(PORTFOLIO_SORTS).catch('address'),
  direction: z.enum(['asc', 'desc']).catch('asc'),
});
export type Criteria = z.infer<typeof criteriaSchema>;

export const DEFAULT_CRITERIA: Criteria = criteriaSchema.parse({});

export function savedFilters(criteria: Criteria, layout: PortfolioLayout): SavedViewFilters {
  const defaults: Readonly<Record<string, string>> = DEFAULT_CRITERIA;
  const entries = Object.entries(criteria).filter(([key, value]) => value !== defaults[key]);
  return { ...Object.fromEntries(entries), ...(layout === 'list' ? {} : { layout }) };
}

export function fromSavedFilters(filters: SavedViewFilters): { criteria: Criteria; layout: PortfolioLayout } {
  return { criteria: criteriaSchema.parse(filters), layout: z.enum(LAYOUTS).catch('list').parse(filters.layout) };
}

export function portfolioQuery(criteria: Criteria, page: number, perPage: number): Query {
  return {
    q: criteria.q.trim() === '' ? undefined : criteria.q.trim(),
    search_in: criteria.q.trim() === '' || criteria.searchIn === 'all' ? undefined : criteria.searchIn,
    view: criteria.view === 'all' ? undefined : criteria.view,
    letting: criteria.letting || undefined,
    unit_type: criteria.unitType || undefined,
    city: criteria.city || undefined,
    mandant: criteria.mandant || undefined,
    tenant: criteria.tenant || undefined,
    property: criteria.property || undefined,
    debt: criteria.debt || undefined,
    sort: criteria.sort,
    direction: criteria.direction,
    page,
    per_page: perPage,
  };
}
