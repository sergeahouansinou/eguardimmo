import type { ApiClient, Query } from "@eguardimmo/api";
import { createOrgTransport } from "@/features/org/transport";
import type { Journal } from "../schemas";
import { MESSAGES, createApiComptabiliteSource } from "../source";
import type { ComptabiliteSource } from "../source";
import { balancesResponse, leaseMovementsResponse, linesResponse, partiesResponse, payoutDateResponse, summaryResponse, trustOverviewResponse } from "./schemas";
import type { AccountBalance, LeaseMovements, LedgerSummary, LinesPage, PartiesPage, TrustReconciliation } from "./schemas";

export const PARTIES_PER_PAGE = 100;

export interface LinesQuery {
  currency: string;
  order: "date" | "party";
  account?: string | undefined;
  party?: string | undefined;
  lease?: string | undefined;
  from?: string | undefined;
  to?: string | undefined;
  journals?: readonly Journal[] | undefined;
  lettering?: "open" | "matched" | undefined;
  side?: "debit" | "credit" | undefined;
  amountMin?: number | undefined;
  amountMax?: number | undefined;
  q?: string | undefined;
  searchIn?: string | undefined;
  debtorsOnly?: boolean | undefined;
  page: number;
  perPage: number;
}

export interface MovementsQuery {
  currency: string;
  from: string;
  to: string;
  q?: string | undefined;
  movement?: "debit" | "credit" | undefined;
  lettering?: "open" | "matched" | undefined;
  page: number;
  perPage: number;
}

export interface LedgerApi extends Pick<ComptabiliteSource, "leases" | "matchLines" | "unmatch"> {
  lines: (query: LinesQuery) => Promise<LinesPage>;
  summary: (currency: string) => Promise<LedgerSummary>;
  parties: (accountId: string, currency: string, asOf: string) => Promise<PartiesPage>;
  balances: (asOf: string, from?: string) => Promise<AccountBalance[]>;
  movements: (leaseId: string, query: MovementsQuery) => Promise<LeaseMovements>;
  nextPayoutOn: () => Promise<string | null>;
  trustReconciliation: () => Promise<TrustReconciliation>;
}

export function linesParams(query: LinesQuery): Query {
  const journals = Object.fromEntries((query.journals ?? []).map((journal, index) => [`journals[${String(index)}]`, journal]));
  return {
    currency: query.currency,
    order: query.order,
    account: query.account,
    party: query.party,
    lease: query.lease,
    from: query.from,
    to: query.to,
    ...journals,
    lettering: query.lettering,
    // « open » seul inclut les comptes non lettrables (banque, produits).
    third_party: query.lettering === "open" ? 1 : undefined,
    side: query.side,
    amount_min: query.amountMin,
    amount_max: query.amountMax,
    q: query.q,
    in: query.q === undefined ? undefined : query.searchIn,
    debtors_only: query.debtorsOnly === true ? 1 : undefined,
    page: query.page,
    per_page: query.perPage,
  };
}

export function createLedgerApi(options: { client: ApiClient; organizationId: string | null }): LedgerApi {
  const transport = createOrgTransport(options.client, options.organizationId, { messages: MESSAGES });
  const base = createApiComptabiliteSource(options);
  return {
    leases: base.leases,
    matchLines: base.matchLines,
    unmatch: base.unmatch,
    lines: (query) => transport.get("/accounting/lines", linesResponse, linesParams(query)),
    summary: (currency) => transport.get("/accounting/ledger/summary", summaryResponse, { currency }),
    parties: (accountId, currency, asOf) =>
      transport.get(`/accounting/accounts/${encodeURIComponent(accountId)}/parties`, partiesResponse, { currency, as_of: asOf, per_page: PARTIES_PER_PAGE }),
    balances: (asOf, from) => transport.get("/accounting/accounts", balancesResponse, { as_of: asOf, from }),
    movements: (leaseId, query) =>
      transport.get(`/accounting/leases/${encodeURIComponent(leaseId)}/movements`, leaseMovementsResponse, {
        currency: query.currency,
        from: query.from,
        to: query.to,
        q: query.q,
        movement: query.movement,
        lettering: query.lettering,
        page: query.page,
        per_page: query.perPage,
      }),
    nextPayoutOn: () => transport.get("/reporting/funds/payouts", payoutDateResponse),
    trustReconciliation: () => transport.get("/banking/overview", trustOverviewResponse),
  };
}
