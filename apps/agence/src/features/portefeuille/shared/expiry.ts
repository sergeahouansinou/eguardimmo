import { parseDay } from "@/lib/dates";

export interface ExpiryOption {
  value: string;
  label: string;
}

export function expiryOptions(todayIso: string): ExpiryOption[] {
  const year = parseDay(todayIso).year;
  return [
    { value: "toutes", label: "Toutes" },
    { value: String(year), label: `En ${String(year)}` },
    { value: String(year + 1), label: `En ${String(year + 1)}` },
    { value: String(year + 2), label: `En ${String(year + 2)} ou après` },
  ];
}

export function matchesExpiry(expiry: string, todayIso: string, endIso: string): boolean {
  if (expiry === "toutes") return true;
  const year = Number(endIso.slice(0, 4));
  return expiry === String(parseDay(todayIso).year + 2) ? year >= Number(expiry) : year === Number(expiry);
}
