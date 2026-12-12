'use client';

import { useAfterHydration } from '@eguardimmo/shell';
import { useQuery } from '@tanstack/react-query';
import { recoveryKeys } from '../finances/recovery/hooks';
import { useOptionalRecoverySource } from '../finances/recovery/source';

export function useDebtDays(enabled: boolean): ReadonlyMap<string, number> | null {
  const source = useOptionalRecoverySource();
  const active = enabled && source !== null;
  const query = useQuery({ queryKey: recoveryKeys.debtors(), queryFn: () => (source ? source.debtors() : Promise.reject(new Error('Source absente'))), enabled: active, retry: false });
  const settled = useAfterHydration(query);
  if (!active || !settled.data) return null;
  return new Map(settled.data.debtors.map((debtor) => [debtor.partyId, debtor.daysOverdue]));
}
