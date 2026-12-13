'use client';

import { useCallback, useMemo, useSyncExternalStore } from 'react';

const CHANGE_EVENT = 'eg-stored-value';

function read(key: string): string | null {
  try {
    return window.localStorage.getItem(key);
  } catch {
    return null;
  }
}

function subscribe(onChange: () => void): () => void {
  window.addEventListener('storage', onChange);
  window.addEventListener(CHANGE_EVENT, onChange);
  return () => {
    window.removeEventListener('storage', onChange);
    window.removeEventListener(CHANGE_EVENT, onChange);
  };
}

export function useStoredValue<T extends string>(
  key: string,
  allowed: readonly T[],
  fallback: T,
): [T, (value: T) => void] {
  const raw = useSyncExternalStore(subscribe, () => read(key), () => null);
  const value = allowed.find((candidate) => candidate === raw) ?? fallback;
  const setValue = useCallback(
    (next: T) => {
      try {
        window.localStorage.setItem(key, next);
      } catch {
        return;
      }
      window.dispatchEvent(new Event(CHANGE_EVENT));
    },
    [key],
  );
  return [value, setValue];
}

function isRecent(raw: string | null, windowMs: number): boolean {
  const at = raw === null ? Number.NaN : Number(raw);
  return Number.isFinite(at) && Date.now() - at < windowMs;
}

export function useRecentMark(key: string, windowMs: number): [boolean, () => void] {
  const recent = useSyncExternalStore(subscribe, () => isRecent(read(key), windowMs), () => false);
  const mark = useCallback(() => {
    try {
      window.localStorage.setItem(key, String(Date.now()));
    } catch {
      return;
    }
    window.dispatchEvent(new Event(CHANGE_EVENT));
  }, [key]);
  return [recent, mark];
}

function parseList(raw: string | null): string[] {
  if (raw === null) return [];
  try {
    const parsed: unknown = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed.filter((item): item is string => typeof item === 'string') : [];
  } catch {
    return [];
  }
}

export function useStoredList(key: string, allowed: readonly string[], max: number): [string[], (values: string[]) => void] {
  const raw = useSyncExternalStore(subscribe, () => read(key), () => null);
  const allowedKey = allowed.join('\n');
  const values = useMemo(() => {
    const known = new Set(allowedKey.split('\n'));
    return [...new Set(parseList(raw))].filter((value) => known.has(value)).slice(0, max);
  }, [raw, allowedKey, max]);
  const setValues = useCallback(
    (next: string[]) => {
      try {
        window.localStorage.setItem(key, JSON.stringify([...new Set(next)].slice(0, max)));
      } catch {
        return;
      }
      window.dispatchEvent(new Event(CHANGE_EVENT));
    },
    [key, max],
  );
  return [values, setValues];
}
