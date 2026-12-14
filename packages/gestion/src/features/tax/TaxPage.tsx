'use client';

import { useGestionNavigation } from '../locataires/kit';
import { useOrgInfoSource } from '../orgapi/source';
import { LandlordTaxPage } from './LandlordTaxPage';
import { MandantStatementsPage } from './MandantStatementsPage';
import { MandantOverviewPage } from './overview/MandantOverviewPage';
import { SummaryDetailPage } from './SummaryDetailPage';

export function TaxPage() {
  const { kind } = useOrgInfoSource();
  return kind === 'agency' ? <AgencyTax /> : <LandlordTaxPage />;
}

function AgencyTax() {
  return useGestionNavigation().search.get('vue') === 'releves' ? <MandantStatementsPage /> : <MandantOverviewPage />;
}

export function TaxDetailPage({ id }: { id: string }) {
  const { kind } = useOrgInfoSource();
  return <SummaryDetailPage id={id} scope={kind === 'agency' ? 'agency' : 'landlord'} />;
}
