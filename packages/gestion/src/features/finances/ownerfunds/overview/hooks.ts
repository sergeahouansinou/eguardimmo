'use client';

import { useMutation } from '@tanstack/react-query';
import { OWNER_FUNDS_ROOT, useOwnerFundsQuery } from '../hooks';
import { useOwnerFundsSource } from '../source';
import type { TrustGroup } from './schemas';
import type { FeesPeriod } from './source';

const key = (...parts: readonly unknown[]) => [...OWNER_FUNDS_ROOT, 'overview', ...parts] as const;

export function usePayoutsOverview(month: string) {
  const source = useOwnerFundsSource();
  return useOwnerFundsQuery(key('payouts', month), () => source.payoutsOverview(month));
}

export function usePayoutHistory(mandantId: string | null, cursor: string | null, enabled = true) {
  const source = useOwnerFundsSource();
  return useOwnerFundsQuery(key('history', mandantId, cursor), () => source.payoutHistory(mandantId, cursor), enabled);
}

export function usePayoutDetail(mandantId: string, month: string) {
  const source = useOwnerFundsSource();
  return useOwnerFundsQuery(key('detail', mandantId, month), () => source.payoutDetail(mandantId, month));
}

export function useBatchSummary(batchId: string, month?: string) {
  const source = useOwnerFundsSource();
  return useOwnerFundsQuery(key('batch', batchId, month ?? null), () => source.batchSummary(batchId, month));
}

export function useFeesOverview(period: FeesPeriod) {
  const source = useOwnerFundsSource();
  return useOwnerFundsQuery(key('fees', period.month ?? null, period.year ?? null), () => source.feesOverview(period));
}

export function useTrustBalances(asOf: string, group: TrustGroup) {
  const source = useOwnerFundsSource();
  return useOwnerFundsQuery(key('trust', asOf, group), () => source.trustBalances(asOf, group));
}

export function useClosingChecklist(month: string, enabled = true) {
  const source = useOwnerFundsSource();
  return useOwnerFundsQuery(key('closing', month), () => source.closingChecklist(month), enabled);
}

export function useManagementReportPdf() {
  const source = useOwnerFundsSource();
  return useMutation({ mutationFn: (reportId: string) => source.managementReportPdf(reportId) });
}
