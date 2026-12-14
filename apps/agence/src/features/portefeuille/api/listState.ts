"use client";

import { useEffect, useState } from "react";
import { addDays, parseDay, toIso } from "@/lib/dates";

export type SortDirection = "asc" | "desc";

export interface SortState<K extends string> {
  sort: K;
  direction: SortDirection;
}

export const nextSort = <K extends string>(current: SortState<K>, column: K): SortState<K> => ({
  sort: column,
  direction: current.sort === column && current.direction === "asc" ? "desc" : "asc",
});

export function useDebounced(value: string, delayMs = 250): string {
  const [debounced, setDebounced] = useState(value);
  useEffect(() => {
    const timer = setTimeout(() => { setDebounced(value); }, delayMs);
    return () => { clearTimeout(timer); };
  }, [value, delayMs]);
  return debounced;
}

export const EXPIRY_VALUES = ["", "90j", "annee", "annee_suivante"] as const;
export type ExpiryValue = (typeof EXPIRY_VALUES)[number];

export function localToday(now: Date = new Date()): string {
  return toIso(now.getFullYear(), now.getMonth() + 1, now.getDate());
}

export function expiryChoices(todayIso: string): { value: Exclude<ExpiryValue, "">; label: string }[] {
  const { year } = parseDay(todayIso);
  return [
    { value: "90j", label: "Dans les 90 jours" },
    { value: "annee", label: `En ${String(year)}` },
    { value: "annee_suivante", label: `En ${String(year + 1)}` },
  ];
}

export function expiryBounds(value: ExpiryValue, todayIso: string): { end_from?: string; end_to?: string } {
  if (value === "") return {};
  if (value === "90j") return { end_from: todayIso, end_to: addDays(todayIso, 90) };
  const year = parseDay(todayIso).year + (value === "annee_suivante" ? 1 : 0);
  return { end_from: toIso(year, 1, 1), end_to: toIso(year, 12, 31) };
}
