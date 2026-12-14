import type { ApiClient } from "@eguardimmo/api";
import type { SearchGroup } from "@eguardimmo/shell";
import type { z } from "zod";

export const ITEMS_LIMIT = 5;

export class UnexpectedSearchResponseError extends Error {
  constructor() {
    super("Réponse inattendue de la recherche.");
    this.name = "UnexpectedSearchResponseError";
  }
}

export function createGet(client: ApiClient, organizationId: string) {
  const base = `/api/v1/org/${encodeURIComponent(organizationId)}`;
  return async <S extends z.ZodType>(schema: S, path: string, query?: Record<string, string | number>): Promise<z.output<S>> => {
    const parsed = schema.safeParse(await client.get(`${base}${path}`, query));
    if (!parsed.success) throw new UnexpectedSearchResponseError();
    return parsed.data;
  };
}

export type Get = ReturnType<typeof createGet>;

export interface Task {
  label: string;
  run: () => Promise<SearchGroup[]>;
}

export const plural = (count: number, one: string, many: string): string => `${String(count)} ${count > 1 ? many : one}`;
export const frenchDate = (iso: string): string => iso.slice(0, 10).split("-").reverse().join("/");
export const of = (name: string): string => (/^[aàâeéèêëiîïoôuùûh]/i.test(name) ? `d’${name}` : `de ${name}`);
