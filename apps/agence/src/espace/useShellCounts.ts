import type { ApiClient } from "@eguardimmo/api";
import type { ShellCounts } from "@eguardimmo/shell";
import { useQueries } from "@tanstack/react-query";
import { z } from "zod";

const total = z.number().int().nonnegative();

interface CountSource {
  key: string;
  path: (organization: string) => string;
  query?: Record<string, string | number>;
  read: (payload: unknown) => number;
}

export const COUNT_SOURCES: readonly CountSource[] = [
  {
    key: "biens",
    path: (organization) => `/api/v1/org/${organization}/reporting/portfolio`,
    query: { per_page: 1 },
    read: (payload) => z.object({ kpis: z.object({ units: z.object({ under_mandate: total }) }) }).parse(payload).kpis.units.under_mandate,
  },
  {
    key: "impayes",
    path: (organization) => `/api/v1/org/${organization}/recovery/debts`,
    query: { per_page: 1 },
    read: (payload) => z.object({ meta: z.object({ tabs: z.object({ current: total }) }) }).parse(payload).meta.tabs.current,
  },
  {
    key: "reversements",
    path: (organization) => `/api/v1/org/${organization}/reporting/home/agency-payouts`,
    read: (payload) => z.object({ data: z.object({ mandants_with_payable: total }) }).parse(payload).data.mandants_with_payable,
  },
  {
    key: "comptesRendus",
    path: (organization) => `/api/v1/org/${organization}/reporting/home/agency-alerts`,
    read: (payload) => z.object({ data: z.object({ reports_due: z.object({ count: total }) }) }).parse(payload).data.reports_due.count,
  },
  {
    key: "banque",
    path: (organization) => `/api/v1/org/${organization}/banking/counts`,
    read: (payload) => z.object({ data: z.object({ unmatched: total, suggested: total }) }).parse(payload).data.unmatched,
  },
  {
    key: "taches",
    path: (organization) => `/api/v1/org/${organization}/planning/tasks`,
    query: { per_page: 1 },
    read: (payload) => z.object({ meta: z.object({ tabs: z.object({ open: total }) }) }).parse(payload).meta.tabs.open,
  },
  {
    key: "interventions",
    path: (organization) => `/api/v1/org/${organization}/interventions`,
    query: { per_page: 1 },
    read: (payload) => z.object({ meta: z.object({ tabs: z.object({ open: total }) }) }).parse(payload).meta.tabs.open,
  },
  {
    key: "assurances",
    path: (organization) => `/api/v1/org/${organization}/reporting/insurances/summary`,
    read: (payload) => z.object({ data: z.object({ missing: total }) }).parse(payload).data.missing,
  },
];

export interface CountSession {
  client: ApiClient;
  organization: string;
}

async function readCount(client: ApiClient, organization: string, source: CountSource): Promise<number> {
  return source.read(await client.get(source.path(organization), source.query));
}

export function useShellCounts(session: CountSession | null): ShellCounts {
  const organization = session?.organization;
  const results = useQueries({
    queries: COUNT_SOURCES.map((source) => ({
      queryKey: ["coquille", organization, source.key],
      queryFn: () => (session ? readCount(session.client, session.organization, source) : Promise.reject(new Error("Session absente"))),
      enabled: session !== null,
      retry: false,
      staleTime: 300_000,
      refetchOnWindowFocus: false,
    })),
  });
  return Object.fromEntries(
    COUNT_SOURCES.flatMap((source, index) => {
      const value = results[index]?.data;
      return value === undefined ? [] : [[source.key, value]];
    }),
  );
}
