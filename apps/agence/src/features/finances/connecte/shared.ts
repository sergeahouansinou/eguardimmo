import { addDays, addMonths, monthName, parseDay } from "@/lib/dates";
import { formatCurrency } from "@/lib/currency";
import { z } from "zod";
import type { Money } from "./schemas";

const EXPORT_PAGE_SIZE = 100;
const EXPORT_MAX_PAGES = 50;

export const cash = (money: Money): string => formatCurrency(money.amount, money.currency);
export const amount = (money: Money): string => formatCurrency(money.amount, money.currency, { fixed: true });

export const capitalize = (text: string): string => `${text.charAt(0).toUpperCase()}${text.slice(1)}`;

export function monthLabel(month: string): string {
  const day = `${month}-01`;
  return `${monthName(day)} ${String(parseDay(day).year)}`;
}

export const nextMonthName = (todayIso: string): string => monthName(addMonths(`${todayIso.slice(0, 7)}-01`, 1));

export function monthBounds(month: string): { from: string; to: string } {
  const from = `${month}-01`;
  return { from, to: addDays(addMonths(from, 1), -1) };
}

export function monthsAround(todayIso: string, selected: string): { value: string; label: string }[] {
  const first = `${todayIso.slice(0, 7)}-01`;
  const months = Array.from({ length: 26 }, (_, index) => addMonths(first, 2 - index).slice(0, 7));
  if (!months.includes(selected)) months.push(selected);
  return months.map((month) => ({ value: month, label: capitalize(monthLabel(month)) }));
}

export function pageSummary(meta: { page: number; per_page: number; total: number }, shown: number): string {
  const first = meta.total === 0 || shown === 0 ? 0 : (meta.page - 1) * meta.per_page + 1;
  return `Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + shown - 1)} sur ${String(meta.total)}`;
}

export async function collectPages<Row>(load: (page: number, perPage: number) => Promise<{ data: Row[]; meta: { last_page: number } }>): Promise<{ rows: Row[]; truncated: boolean }> {
  const rows: Row[] = [];
  for (let page = 1; page <= EXPORT_MAX_PAGES; page += 1) {
    const result = await load(page, EXPORT_PAGE_SIZE);
    rows.push(...result.data);
    if (page >= result.meta.last_page) return { rows, truncated: false };
  }
  return { rows, truncated: true };
}

export const savedText = z.string().max(100).catch("");
export const savedId = z.union([z.guid(), z.literal("")]).catch("");
export const savedDay = z.union([z.iso.date(), z.literal("")]).catch("");
export const savedPerPage = z.number().refine((size) => [25, 50, 100].includes(size)).catch(25);
export const savedMinor = z.number().int().nonnegative().nullable().catch(null);
export const savedDirection = (fallback: "asc" | "desc") => z.enum(["asc", "desc"]).catch(fallback);
