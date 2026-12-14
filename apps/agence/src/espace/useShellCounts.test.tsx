import { createApiClient } from "@eguardimmo/api";
import { useShellChrome } from "@eguardimmo/shell";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render, renderHook, screen, waitFor } from "@testing-library/react";
import type { ReactNode } from "react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { AgencyChrome } from "./AgencyChrome";
import { useShellCounts } from "./useShellCounts";

const ORG = "01934f6e-0000-7000-8000-000000000001";
const BASE = `/api/v1/org/${ORG}`;

function wrapper({ children }: { children: ReactNode }) {
  return <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>;
}

function stubCounts(replies: Record<string, unknown>) {
  const calls: string[] = [];
  vi.stubGlobal(
    "fetch",
    vi.fn((input: RequestInfo | URL) => {
      const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.href : input.url);
      calls.push(`${url.pathname}${url.search}`);
      const body = replies[url.pathname];
      return Promise.resolve(new Response(JSON.stringify(body ?? {}), { status: body === undefined ? 403 : 200 }));
    }),
  );
  return calls;
}

const session = { client: createApiClient({ baseUrl: "http://api.test" }), organization: ORG };

afterEach(() => { vi.unstubAllGlobals(); });

describe("compteurs de la coquille", () => {
  it("lit chaque compteur sur son API, y compris un vrai zéro", async () => {
    const calls = stubCounts({
      [`${BASE}/reporting/portfolio`]: { data: [], meta: { total: 16 }, kpis: { units: { total: 16, under_mandate: 14 } } },
      [`${BASE}/recovery/debts`]: { data: [], meta: { tabs: { current: 3, plan: 1, procedure: 0, settled: 2 } } },
      [`${BASE}/reporting/home/agency-payouts`]: { data: { mandants_with_payable: 6 } },
      [`${BASE}/reporting/home/agency-alerts`]: { data: { reports_due: { count: 0, mandant_ids: [] } } },
      [`${BASE}/banking/counts`]: { data: { unmatched: 7, suggested: 1 } },
      [`${BASE}/planning/tasks`]: { data: [], meta: { tabs: { mine: 2, team: 5, overdue: 1, done: 9, open: 5 } } },
      [`${BASE}/interventions`]: { data: [], meta: { tabs: { open: 3, done: 8, archived: 0 } } },
      [`${BASE}/reporting/insurances/summary`]: { data: { total: 14, conforming: 12, missing: 2, expiring: 1, to_process: 3, pending_submissions: 0 } },
    });
    const { result } = renderHook(() => useShellCounts(session), { wrapper });
    await waitFor(() => { expect(result.current).toEqual({ biens: 14, impayes: 3, reversements: 6, comptesRendus: 0, banque: 7, taches: 5, interventions: 3, assurances: 2 }); });
    expect(calls).toContain(`${BASE}/planning/tasks?per_page=1`);
    expect(calls).toContain(`${BASE}/interventions?per_page=1`);
    expect(calls).toContain(`${BASE}/recovery/debts?per_page=1`);
    expect(calls).toContain(`${BASE}/reporting/portfolio?per_page=1`);
  });

  it("n'affiche aucun compteur quand la lecture est refusée ou illisible", async () => {
    const calls = stubCounts({
      [`${BASE}/recovery/debts`]: { data: [] },
      [`${BASE}/reporting/home/agency-payouts`]: { data: { mandants_with_payable: 2 } },
    });
    const { result } = renderHook(() => useShellCounts(session), { wrapper });
    await waitFor(() => { expect(result.current).toEqual({ reversements: 2 }); });
    expect(calls).toHaveLength(8);
  });

  it("n'interroge rien sans session d'organisation", () => {
    const calls = stubCounts({});
    const { result } = renderHook(() => useShellCounts(null), { wrapper });
    expect(result.current).toEqual({});
    expect(calls).toEqual([]);
  });
});

describe("habillage agence de la coquille", () => {
  it("fournit la marque et le bouton « Nouveau », sans portée de recherche hors session", () => {
    function Probe() {
      const chrome = useShellChrome();
      return <p>{[chrome?.brand, chrome?.spaceTag, chrome?.createLabel, chrome?.searchScopes?.length ?? 0].join("|")}</p>;
    }
    render(<AgencyChrome><Probe /></AgencyChrome>, { wrapper });
    expect(screen.getByText("eGuardImmo|Agence|Nouveau|0")).toBeTruthy();
  });
});
