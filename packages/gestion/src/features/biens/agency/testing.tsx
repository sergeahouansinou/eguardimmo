import { SavedViewsProvider } from '@eguardimmo/shell';
import { ToastProvider, TooltipProvider } from '@eguardimmo/ui';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render } from '@testing-library/react';
import type { ComponentProps, ReactElement } from 'react';
import { vi } from 'vitest';
import { createApiActivitySource } from '../../activity/api/source';
import { ActivitySourceProvider } from '../../activity/source';
import { createApiConformiteSource } from '../../conformite/api/conformiteSource';
import * as conformite from '../../conformite/api/responses.fixtures';
import { createApiLibrarySource } from '../../conformite/library/api/librarySource';
import * as library from '../../conformite/library/api/responses.fixtures';
import { LibrarySourceProvider } from '../../conformite/library/source';
import { ConformiteSourceProvider } from '../../conformite/source';
import { createApiDirectorySource } from '../../directory/api/source';
import { cursorPageFixture, linkPageFixture, propertyLinkFixture, categoryFixture } from '../../directory/api/fixtures';
import { DirectorySourceProvider } from '../../directory/source';
import { createApiRentSource } from '../../finances/rent/api/rentSource';
import * as rent from '../../finances/rent/api/responses.fixtures';
import { RentSourceProvider } from '../../finances/rent/source';
import { GestionDataModeProvider, GestionNavigationProvider } from '../../locataires';
import { createApiMaintenanceSource } from '../../maintenance/api/maintenanceSource';
import * as maintenance from '../../maintenance/api/responses.fixtures';
import { MaintenanceSourceProvider } from '../../maintenance/source';
import { OrgInfoSourceProvider } from '../../orgapi/source';
import { orgInfoStub } from '../../orgapi/testing';
import { createApiBiensSource } from '../api/apiSource';
import { mockApi, orgPath } from '../api/testing';
import type { MockRoute } from '../api/testing';
import type { MandatEnvironment } from '../environment';
import { BiensProviders } from '../provider';
import { IDS, photosList, portfolioPage, unitDetail } from './api/fixtures';
import { createPortfolioSource } from './api/portfolioSource';
import { PortfolioSourceProvider } from './source';

export const url = (path: string): string => orgPath(IDS.org, path);
export const portfolioUrl = url('/reporting/portfolio');

export const listRoutes = (body: unknown = portfolioPage()): Record<string, MockRoute> => ({
  [`GET ${portfolioUrl}`]: { body },
  [`GET ${url('/saved-views')}`]: { body: { data: [] } },
});

const paymentsBody = {
  ...rent.paymentsPage,
  data: [{ ...rent.paymentFull.data, received_on: '2026-11-03', amount: { amount: 70000, currency: 'EUR' }, replayed: null, receipts: null }],
  meta: { ...rent.paymentsPage.meta, next_cursor: null },
};

export const ficheRoutes = (unitId: string = IDS.unitPaid, body: unknown = unitDetail()): Record<string, MockRoute> => ({
  [`GET ${url(`/reporting/portfolio/${unitId}`)}`]: { body },
  [`GET ${url(`/units/${unitId}/photos`)}`]: { body: photosList },
  [`GET ${url('/rent/payments')}`]: { body: paymentsBody },
  [`GET ${url('/rent/installments')}`]: { body: rent.upcomingPage },
  [`GET ${url('/interventions')}`]: { body: maintenance.interventionsPage },
  [`GET ${url('/documents/certificates')}`]: {
    body: { ...conformite.certificatesPage, data: [{ ...conformite.certificateDpe.data, subject: { type: 'unit', id: unitId } }], meta: { ...conformite.certificatesPage.meta, next_cursor: null } },
  },
  [`GET ${url('/catalog/vocabularies/certificate_type/terms')}`]: { body: conformite.certificateTypes },
  [`GET ${url(`/properties/${IDS.property}/contacts`)}`]: {
    body: linkPageFixture([propertyLinkFixture({ property_id: IDS.property, party: { id: IDS.mandant, display_name: 'Cabinet Lefèvre', kind: 'company', is_anonymized: false }, category: categoryFixture({ key: 'syndic', semantic_key: 'syndic' }) })]),
  },
  [`GET ${url('/documents/library')}`]: { body: library.libraryPage },
  [`GET ${url('/activity')}`]: { body: cursorPageFixture([]) },
});

function TestLink({ children, ...props }: ComponentProps<'a'> & { href: string }) {
  return <a {...props}>{children}</a>;
}

export interface AgencyRenderOptions {
  pathname?: string;
  mandat?: MandatEnvironment;
}

export function renderAgency(ui: ReactElement, routes: Record<string, MockRoute>, { pathname = '/biens', mandat = {} }: AgencyRenderOptions = {}) {
  const mock = mockApi(routes);
  const { client: api, fetchImpl } = mock;
  const scope = { client: api, organizationId: IDS.org };
  const now = () => new Date('2026-11-17T10:00:00Z');
  const push = vi.fn<(href: string) => void>();
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const view = render(
    <QueryClientProvider client={client}>
      <TooltipProvider>
        <ToastProvider>
          <GestionDataModeProvider mode="api">
            <GestionNavigationProvider value={{ Link: TestLink, push, search: new URLSearchParams() }}>
              <OrgInfoSourceProvider source={orgInfoStub()}>
                <RentSourceProvider source={createApiRentSource({ ...scope, role: 'manager' }, { now, fetchImpl })}>
                  <MaintenanceSourceProvider source={createApiMaintenanceSource({ ...scope, role: 'owner', kind: 'agency' }, { now, fetchImpl })}>
                    <ConformiteSourceProvider source={createApiConformiteSource({ ...scope, role: 'manager' }, { fetchImpl })}>
                      <LibrarySourceProvider source={createApiLibrarySource({ ...scope, role: 'manager' }, { fetchImpl })}>
                        <DirectorySourceProvider source={createApiDirectorySource({ ...scope, role: 'owner', kind: 'agency' }, { fetchImpl })}>
                          <ActivitySourceProvider source={createApiActivitySource(scope, { fetchImpl })}>
                            <SavedViewsProvider client={api} organizationId={IDS.org}>
                              <BiensProviders source={createApiBiensSource(scope, { now })} environment={{ Link: TestLink, pathname, push, mandat }}>
                                <PortfolioSourceProvider source={createPortfolioSource(scope)}>{ui}</PortfolioSourceProvider>
                              </BiensProviders>
                            </SavedViewsProvider>
                          </ActivitySourceProvider>
                        </DirectorySourceProvider>
                      </LibrarySourceProvider>
                    </ConformiteSourceProvider>
                  </MaintenanceSourceProvider>
                </RentSourceProvider>
              </OrgInfoSourceProvider>
            </GestionNavigationProvider>
          </GestionDataModeProvider>
        </ToastProvider>
      </TooltipProvider>
    </QueryClientProvider>,
  );
  return { ...view, ...mock, push };
}
