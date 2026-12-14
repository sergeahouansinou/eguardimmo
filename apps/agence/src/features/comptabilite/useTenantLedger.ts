"use client";

import { todayIso } from "@/features/org/today";
import { useAccounts, useLedger } from "./hooks";

export const LEDGER_START = "2000-01-01";

export function useTenantLedger(partyId: string, currency: string, period: { from: string; to: string } = { from: LEDGER_START, to: todayIso() }, enabled = true) {
  const accounts = useAccounts();
  const account = accounts.data?.find((item) => item.role === "tenant_receivable");
  const ledger = useLedger(account === undefined || !enabled ? null : { account: account.id, currency, from: period.from, to: period.to, party: partyId });
  return { accounts, missingAccount: accounts.data !== undefined && account === undefined, ledger };
}
