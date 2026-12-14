import type { OwnerFundsTransport } from '../api/ownerFundsTransport';
import { batchSummarySchema, closingChecklistSchema, feesOverviewSchema, payoutDetailSchema, payoutHistorySchema, payoutsOverviewSchema, trustBalancesSchema } from './schemas';
import type { BatchSummary, ClosingChecklist, FeesOverview, PayoutDetail, PayoutHistory, PayoutsOverview, TrustBalances, TrustGroup } from './schemas';

export interface FeesPeriod {
  month?: string | undefined;
  year?: string | undefined;
}

export interface OverviewSource {
  payoutsOverview: (month: string) => Promise<PayoutsOverview>;
  payoutHistory: (mandantId: string | null, cursor: string | null) => Promise<PayoutHistory>;
  payoutDetail: (mandantId: string, month: string) => Promise<PayoutDetail>;
  batchSummary: (batchId: string, month: string | undefined) => Promise<BatchSummary>;
  feesOverview: (period: FeesPeriod) => Promise<FeesOverview>;
  trustBalances: (asOf: string, group: TrustGroup) => Promise<TrustBalances>;
  closingChecklist: (month: string) => Promise<ClosingChecklist>;
  managementReportPdf: (reportId: string) => Promise<Blob>;
}

const segment = (id: string): string => encodeURIComponent(id);
const funds = (path: string): string => `/reporting/funds${path}`;

export function createOverviewSource(transport: OwnerFundsTransport): OverviewSource {
  return {
    payoutsOverview: async (month) => (await transport.get(funds('/payouts'), payoutsOverviewSchema, { month })).data,
    payoutHistory: (mandantId, cursor) => transport.get(funds('/payouts/history'), payoutHistorySchema, { per_page: 25, mandant: mandantId ?? undefined, cursor }),
    payoutDetail: async (mandantId, month) => (await transport.get(funds(`/payouts/mandants/${segment(mandantId)}`), payoutDetailSchema, { month })).data,
    batchSummary: async (batchId, month) => (await transport.get(funds(`/payouts/batches/${segment(batchId)}`), batchSummarySchema, { month })).data,
    feesOverview: async ({ month, year }) => (await transport.get(funds('/fees'), feesOverviewSchema, { month, year })).data,
    trustBalances: async (asOf, group) => (await transport.get(funds('/trust'), trustBalancesSchema, { as_of: asOf, group })).data,
    closingChecklist: async (month) => (await transport.get(funds('/closing'), closingChecklistSchema, { month })).data,
    managementReportPdf: (reportId) => transport.file(`/reporting/management-reports/${segment(reportId)}/pdf`, ['application/pdf']),
  };
}
