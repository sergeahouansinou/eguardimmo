import { ToastProvider, TooltipProvider } from "@eguardimmo/ui";
import { render } from "@testing-library/react";
import type { ReactNode } from "react";
import { vi } from "vitest";
import { Providers } from "@/app/providers";
import responses from "./responses.json";

export { responses };

export const ORG = "01934f6e-0000-7000-8000-00000000000b";
export const org = (path: string): string => `/api/v1/org/${ORG}${path}`;
export const reporting = (path: string): string => org(`/reporting${path}`);

export interface Call {
  method: string;
  path: string;
  search: URLSearchParams;
}

export interface Reply {
  status?: number;
  body: unknown;
}

export const emptyPage = { data: [], links: { first: null, last: null, prev: null, next: null }, meta: { per_page: 100, next_cursor: null, prev_cursor: null } };

export function stubApi(routes: Record<string, Reply> = {}, role = "owner") {
  const calls: Call[] = [];
  const all: Record<string, Reply> = {
    "/api/v1/me/profiles": { body: { data: [{ space: "organization", label: "Agence Soleil", meta: { organization: ORG, kind: "agency", role } }] } },
    ...routes,
  };
  vi.stubGlobal(
    "fetch",
    vi.fn<typeof fetch>((input, init) => {
      const url = new URL(typeof input === "string" ? input : input instanceof URL ? input.toString() : input.url);
      calls.push({ method: init?.method ?? "GET", path: url.pathname, search: url.searchParams });
      const reply = all[url.pathname] ?? { body: emptyPage };
      return Promise.resolve(new Response(JSON.stringify(reply.body), { status: reply.status ?? 200, headers: { "Content-Type": "application/json" } }));
    }),
  );
  return { calls, callsTo: (path: string) => calls.filter((call) => call.path === path) };
}

export function renderScreen(children: ReactNode) {
  return render(
    <Providers>
      <TooltipProvider>
        <ToastProvider>{children}</ToastProvider>
      </TooltipProvider>
    </Providers>,
  );
}
