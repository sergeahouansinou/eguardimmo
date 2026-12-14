import { addDays, addMonths, daysBetween, formatDay, parseDay, toIso } from "@/lib/dates";
import { monthBounds, monthLabel } from "../shared";

export const PERIOD_PRESETS = ["today", "week", "month", "last_month", "quarter", "year", "custom"] as const;
export type PeriodPreset = (typeof PERIOD_PRESETS)[number];

export const PRESET_LABELS: Readonly<Record<PeriodPreset, string>> = {
  today: "Aujourd’hui",
  week: "7 derniers jours",
  month: "Ce mois-ci",
  last_month: "Mois dernier",
  quarter: "Ce trimestre",
  year: "Cette année",
  custom: "Personnalisée",
};

export interface Period {
  from: string;
  to: string;
}

export function presetPeriod(preset: Exclude<PeriodPreset, "custom">, todayIso: string): Period {
  const month = todayIso.slice(0, 7);
  const { year, month: index } = parseDay(todayIso);
  if (preset === "today") return { from: todayIso, to: todayIso };
  if (preset === "week") return { from: addDays(todayIso, -6), to: todayIso };
  if (preset === "month") return monthBounds(month);
  if (preset === "last_month") return monthBounds(addMonths(`${month}-01`, -1).slice(0, 7));
  if (preset === "quarter") {
    const start = toIso(year, index - ((index - 1) % 3), 1);
    return { from: start, to: addDays(addMonths(start, 3), -1) };
  }
  return { from: toIso(year, 1, 1), to: toIso(year, 12, 31) };
}

export function periodError({ from, to }: Period): string | null {
  if (from === "" || to === "") return "Indiquez les deux dates.";
  if (to < from) return "La date de fin précède la date de début.";
  return to > addMonths(from, 12) ? "La période ne peut pas dépasser un an." : null;
}

export const fullMonth = ({ from, to }: Period): string | null => {
  const month = from.slice(0, 7);
  const bounds = monthBounds(month);
  return bounds.from === from && bounds.to === to ? month : null;
};

const fullMonths = ({ from, to }: Period): number | null => {
  if (from.slice(8) !== "01" || addDays(to, 1).slice(8) !== "01") return null;
  const next = addDays(to, 1);
  return (parseDay(next).year - parseDay(from).year) * 12 + parseDay(next).month - parseDay(from).month;
};

export function previousPeriod(period: Period): Period {
  const months = fullMonths(period);
  if (months !== null) return { from: addMonths(period.from, -months), to: addDays(period.from, -1) };
  const length = daysBetween(period.from, period.to);
  return { from: addDays(period.from, -length - 1), to: addDays(period.from, -1) };
}

export function periodName(period: Period): string {
  const month = fullMonth(period);
  if (month !== null) return monthLabel(month);
  return `${formatDay(period.from)} → ${formatDay(period.to)}`;
}
