import type { Approval, Money, Quote, QuoteStatus } from './model';

const AWAITING_DECISION: readonly QuoteStatus[] = ['received', 'submitted'];
const MS_PER_HOUR = 3_600_000;

export function ceilingExcess(total: Money, ceiling: Money | null): Money | null {
  if (ceiling?.currency !== total.currency) return null;
  const excess = total.amount - ceiling.amount;
  return excess > 0 ? { amount: excess, currency: total.currency } : null;
}

export function responseHours(approval: Pick<Approval, 'requestedAt' | 'decideBefore'>): number {
  return Math.round((Date.parse(approval.decideBefore) - Date.parse(approval.requestedAt)) / MS_PER_HOUR);
}

export const isAwaitingDecision = (quote: Pick<Quote, 'status'>): boolean => AWAITING_DECISION.includes(quote.status);

export function approvalOfQuote(approvals: readonly Approval[], quoteId: string): Approval | undefined {
  return approvals.filter((approval) => approval.quoteId === quoteId && approval.status !== 'withdrawn').at(-1);
}
