import { ToastProvider, TooltipProvider } from '@eguardimmo/ui';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render } from '@testing-library/react';
import type { ComponentProps, ReactElement, ReactNode } from 'react';
import { vi } from 'vitest';
import { GestionApiData } from '../../../api/GestionApiData';
import { accountBody } from '../../finances/recovery/api/debts.fixtures';
import { GestionNavigationProvider } from '../kit/navigation';
import type { GestionNavigation } from '../kit/navigation';
import * as fixtures from './api/fixtures';

export const ORG = fixtures.TENANT_IDS.org;
export const orgPath = (path: string): string => `/api/v1/org/${ORG}${path}`;

export interface Reply {
  status?: number;
  body: unknown;
}

export type Route = Reply | ((search: URLSearchParams) => Reply);

export interface Call {
  method: string;
  path: string;
  search: URLSearchParams;
}

const PROFILES: Reply = { body: { data: [{ space: 'organization', label: 'Agence Soleil', meta: { organization: ORG, kind: 'agency', role: 'owner' } }] } };
const EMPTY_PAGE: Reply = { body: { data: [], meta: { per_page: 25, next_cursor: null } } };

export const listRoutes = (page: unknown = fixtures.tenantsPage()): Record<string, Route> => ({
  [`GET ${orgPath('/reporting/tenants')}`]: { body: page },
});

export const detailRoutes = (): Record<string, Route> => ({
  [`GET ${orgPath(`/reporting/tenants/${fixtures.TENANT_IDS.louis}`)}`]: { body: fixtures.louisDetail },
  [`GET ${orgPath(`/recovery/debtors/${fixtures.TENANT_IDS.louis}/account`)}`]: { body: accountBody },
  [`GET ${orgPath('/rent/installments')}`]: { body: fixtures.installmentsPage },
  [`GET ${orgPath('/documents/library')}`]: (search) => ({ body: fixtures.documentsPage(search.get('subject_type') === 'party' ? 'party' : 'lease') }),
  [`GET ${orgPath('/conversations')}`]: { body: fixtures.threadsPage },
  [`GET ${orgPath(`/parties/${fixtures.TENANT_IDS.louis}/contact-updates`)}`]: EMPTY_PAGE,
});

function stubApi(routes: Record<string, Route>) {
  const calls: Call[] = [];
  vi.stubGlobal(
    'fetch',
    vi.fn<typeof fetch>((input, init) => {
      const url = new URL(typeof input === 'string' ? input : input instanceof URL ? input.toString() : input.url);
      const method = init?.method ?? 'GET';
      calls.push({ method, path: url.pathname, search: url.searchParams });
      const route = url.pathname === '/api/v1/me/profiles' ? PROFILES : routes[`${method} ${url.pathname}`];
      const reply = route === undefined ? { status: 500, body: { title: 'Route non prévue', status: 500 } } : typeof route === 'function' ? route(url.searchParams) : route;
      return Promise.resolve(new Response(JSON.stringify(reply.body), { status: reply.status ?? 200, headers: { 'Content-Type': 'application/json' } }));
    }),
  );
  return calls;
}

function TestLink({ href, children, ...props }: ComponentProps<'a'> & { href: string }) {
  return (
    <a href={href} {...props}>
      {children}
    </a>
  );
}

export function renderAgency(ui: ReactElement, routes: Record<string, Route>, navigation: Partial<GestionNavigation> = {}) {
  const calls = stubApi(routes);
  const push = vi.fn<(href: string) => void>();
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const wrap = (children: ReactNode) => (
    <QueryClientProvider client={client}>
      <TooltipProvider>
        <ToastProvider>
          <GestionApiData apiUrl="https://api.test" authUrl="https://auth.test" kind="agency">
            <GestionNavigationProvider value={{ Link: TestLink, push, search: new URLSearchParams(), ...navigation }}>{children}</GestionNavigationProvider>
          </GestionApiData>
        </ToastProvider>
      </TooltipProvider>
    </QueryClientProvider>
  );
  const view = render(wrap(ui));
  const callsTo = (path: string) => calls.filter((call) => call.path === orgPath(path));
  return { ...view, calls, callsTo, push };
}
