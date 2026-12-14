"use client";

import type { OrganizationSession } from "@eguardimmo/shell";
import { createContext, use } from "react";
import type { ReactNode } from "react";
import { orgKey, useOrgMutation, useOrgQuery } from "@/features/org/queries";
import { useOrgSource } from "@/features/org/useOrgSource";
import { createLedgerApi } from "./source";
import type { LedgerApi, LinesQuery, MovementsQuery } from "./source";

const MODULE = "comptabilite";
const Context = createContext<LedgerApi | null>(null);

export function LedgerApiProvider({ source, children }: { source: LedgerApi; children: ReactNode }) {
  return <Context value={source}>{children}</Context>;
}

function build(session: OrganizationSession): LedgerApi {
  return createLedgerApi({ client: session.client, organizationId: session.organization.organization });
}

function unavailable(): LedgerApi {
  throw new Error("Ces écrans comptables n’existent que sur le serveur.");
}

export function useLedgerApi(): LedgerApi {
  return useOrgSource(use(Context), build, unavailable);
}

function required<T>(value: T | null): T {
  if (value === null) throw new Error("Lecture sans critères.");
  return value;
}

export function useLines(query: LinesQuery | null) {
  const api = useLedgerApi();
  return useOrgQuery(orgKey(MODULE, "lignes", query), async () => api.lines(required(query)), query !== null);
}

export function useSummary(currency: string) {
  const api = useLedgerApi();
  return useOrgQuery(orgKey(MODULE, "synthese", currency), () => api.summary(currency), currency !== "");
}

export function useParties(accountId: string | null, currency: string, asOf: string) {
  const api = useLedgerApi();
  return useOrgQuery(orgKey(MODULE, "tiers", accountId, currency, asOf), async () => api.parties(required(accountId), currency, asOf), accountId !== null && currency !== "");
}

export function useBalances(asOf: string, from?: string, enabled = true) {
  const api = useLedgerApi();
  return useOrgQuery(orgKey(MODULE, "soldes", asOf, from ?? null), () => api.balances(asOf, from), enabled);
}

export function useApiLeases() {
  const api = useLedgerApi();
  return useOrgQuery(orgKey(MODULE, "baux"), () => api.leases());
}

export function useMovements(leaseId: string | null, query: MovementsQuery | null) {
  const api = useLedgerApi();
  return useOrgQuery(orgKey(MODULE, "mouvements", leaseId, query), async () => api.movements(required(leaseId), required(query)), leaseId !== null && query !== null);
}

export function useNextPayout() {
  const api = useLedgerApi();
  return useOrgQuery(orgKey(MODULE, "prochain-reversement"), () => api.nextPayoutOn());
}

export function useTrustReconciliation() {
  const api = useLedgerApi();
  return useOrgQuery(orgKey(MODULE, "rapprochement-mandants"), () => api.trustReconciliation());
}

export function useLineMatching() {
  const api = useLedgerApi();
  return {
    match: useOrgMutation(MODULE, (lineIds: readonly string[]) => api.matchLines(lineIds)),
    unmatch: useOrgMutation(MODULE, (matchId: string) => api.unmatch(matchId)),
  };
}
