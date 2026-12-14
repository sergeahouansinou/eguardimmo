'use client';

import { MissingSourceError, createSourceContext } from '../../locataires/kit/sourceContext';
import type {
  ActInput,
  AgedBalance,
  ActQuery,
  Bailiff,
  Bundle,
  CaseQuery,
  CaseStatus,
  CaseSummary,
  DebtorsSummary,
  OpenCaseInput,
  Page,
  ReceivableIds,
  RecoveryAct,
  RecoveryCase,
  RecoveryPermissions,
  Transmission,
  TransmitInput,
  UnpaidPageResult,
  UnpaidQuery,
} from './model';
import type { DebtorAccount, DebtPage, DebtQuery, ReminderBatch, ReminderTargetIds } from './debtModel';

export interface RecoverySource {
  readonly permissions: RecoveryPermissions;
  unpaid: (query: UnpaidQuery) => Promise<UnpaidPageResult>;
  debtors: () => Promise<DebtorsSummary>;
  agedBalance: (asOf?: string) => Promise<AgedBalance>;
  debts: (query: DebtQuery) => Promise<DebtPage>;
  debtorAccount: (partyId: string, leaseId?: string) => Promise<DebtorAccount>;
  sendReminders: (targets: readonly ReminderTargetIds[], idempotencyKey: string) => Promise<ReminderBatch>;
  cases: (query: CaseQuery) => Promise<Page<CaseSummary>>;
  caseDetail: (id: string) => Promise<RecoveryCase>;
  openCase: (input: OpenCaseInput) => Promise<RecoveryCase>;
  addItems: (caseId: string, ids: ReceivableIds) => Promise<RecoveryCase>;
  removeItem: (caseId: string, itemId: string) => Promise<RecoveryCase>;
  changeStatus: (caseId: string, status: CaseStatus, reason: string) => Promise<RecoveryCase>;
  acts: (caseId: string, query: ActQuery) => Promise<Page<RecoveryAct>>;
  addAct: (caseId: string, input: ActInput) => Promise<RecoveryAct>;
  generateBundle: (caseId: string) => Promise<Bundle>;
  bundle: (id: string) => Promise<Bundle>;
  downloadBundle: (id: string) => Promise<Blob>;
  bailiffs: () => Promise<Bailiff[]>;
  transmit: (bundleId: string, input: TransmitInput) => Promise<Transmission>;
  revoke: (transmissionId: string, reason: string) => Promise<Transmission>;
  resend: (transmissionId: string, validDays: number) => Promise<Transmission>;
}

const context = createSourceContext<RecoverySource>('Recouvrement', () => {
  throw new MissingSourceError('Recouvrement');
});

export const RecoverySourceProvider = context.SourceProvider;
export const useRecoverySource = context.useSource;
export const useOptionalRecoverySource = context.useOptionalSource;
