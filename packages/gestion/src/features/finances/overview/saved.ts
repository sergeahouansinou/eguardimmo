import type { SavedViewFilters } from '@eguardimmo/shell';

export function savedText(saved: SavedViewFilters, key: string): string {
  const value = saved[key];
  return typeof value === 'string' ? value.slice(0, 100) : '';
}

export function savedChoice<Value extends string>(saved: SavedViewFilters, key: string, allowed: readonly Value[], fallback: Value): Value {
  return allowed.find((candidate) => candidate === saved[key]) ?? fallback;
}

export function toSaved(filters: object): SavedViewFilters {
  return Object.fromEntries(Object.entries(filters).filter((entry): entry is [string, string] => typeof entry[1] === 'string' && entry[1] !== ''));
}
