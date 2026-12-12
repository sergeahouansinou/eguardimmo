import type { Money, Report, ReportLine, ReportTotals } from './model';

export function netToPayout(totals: ReportTotals): Money | null {
  const { collected, fees, works, adjustments } = totals;
  if (collected === null || fees === null || works === null) return null;
  return { amount: collected.amount - fees.amount - works.amount + (adjustments?.amount ?? 0), currency: collected.currency };
}

export const arrearsLines = (report: Report): ReportLine[] => (report.lines ?? []).filter((line) => line.kind === 'arrears');

export function arrearsTotal(report: Report): Money | null {
  if (report.lines === null || !report.sections.includes('arrears')) return null;
  return { amount: arrearsLines(report).reduce((sum, line) => sum + line.amount.amount, 0), currency: report.currency };
}
