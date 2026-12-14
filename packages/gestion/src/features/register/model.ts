import { z } from 'zod';

export const PAGE_SIZES = [25, 50, 100] as const;

export const registerMetaSchema = z.object({
  page: z.number().int().positive(),
  per_page: z.number().int().positive(),
  total: z.number().int().nonnegative(),
  last_page: z.number().int().nonnegative(),
  as_of: z.iso.date(),
});
export type RegisterMeta = z.infer<typeof registerMetaSchema>;

export type SortDirection = 'asc' | 'desc';

export interface Sorting<K extends string> {
  sort: K;
  direction: SortDirection;
}

export function nextSorting<K extends string>(current: Sorting<K>, sort: K, descendingFirst: readonly K[] = []): Sorting<K> {
  if (current.sort === sort) return { sort, direction: current.direction === 'asc' ? 'desc' : 'asc' };
  return { sort, direction: descendingFirst.includes(sort) ? 'desc' : 'asc' };
}

export async function allPages<T>(load: (page: number) => Promise<{ data: readonly T[]; meta: RegisterMeta }>): Promise<T[]> {
  const first = await load(1);
  const rows = [...first.data];
  for (let page = 2; page <= first.meta.last_page; page += 1) rows.push(...(await load(page)).data);
  return rows;
}
