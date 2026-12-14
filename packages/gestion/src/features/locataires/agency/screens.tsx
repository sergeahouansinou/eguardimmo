'use client';

import { AgencyTenantsPage } from './AgencyTenantsPage';
import { AgencyTenantPage } from './detail/AgencyTenantPage';
import { AgencyTenancyProvider } from './source';

export function AgencyLocatairesPage() {
  return (
    <AgencyTenancyProvider>
      <AgencyTenantsPage />
    </AgencyTenancyProvider>
  );
}

export function AgencyLocataireDetailPage({ id }: { id: string }) {
  return (
    <AgencyTenancyProvider>
      <AgencyTenantPage id={id} />
    </AgencyTenancyProvider>
  );
}
