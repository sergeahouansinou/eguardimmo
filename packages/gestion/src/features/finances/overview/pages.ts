const PAGE_SIZE = 100;
const MAX_PAGES = 30;

export async function loadAllPages<Row>(load: (page: number, perPage: number) => Promise<{ data: Row[]; meta: { total: number } }>): Promise<Row[]> {
  const rows: Row[] = [];
  for (let page = 1; page <= MAX_PAGES; page += 1) {
    const result = await load(page, PAGE_SIZE);
    rows.push(...result.data);
    if (rows.length >= result.meta.total || result.data.length === 0) return rows;
  }
  throw new Error(`Plus de ${String(MAX_PAGES * PAGE_SIZE)} lignes : affinez les filtres.`);
}

export function pageRange(meta: { page: number; per_page: number; total: number }): { summary: string; hasPrevious: boolean; hasNext: boolean } {
  const first = meta.total === 0 ? 0 : (meta.page - 1) * meta.per_page + 1;
  const last = Math.min(meta.page * meta.per_page, meta.total);
  return { summary: `Affichage de ${String(Math.min(first, meta.total))} à ${String(last)} sur ${String(meta.total)}`, hasPrevious: meta.page > 1, hasNext: last < meta.total };
}

export const countText = (count: number, one: string, many: string): string => `${String(count)} ${count > 1 ? many : one}`;
