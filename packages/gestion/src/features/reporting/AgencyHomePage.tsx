'use client';

import { Button, Icon, KpiGrid, PageHeader } from '@eguardimmo/ui';
import { Plus, ScrollText } from 'lucide-react';
import { useShellData } from '@eguardimmo/shell';
import { ArrearsKpi, FeesKpi, PayoutsKpi, RentKpi } from './AgencyHomeKpis';
import { CertificateBanner, ConformityPanel } from './AgencyHomeConformity';
import { ArrearsByMandantPanel, RenewalsPanel } from './AgencyHomeLists';
import { AgencyPayoutsPanel } from './AgencyHomePayouts';
import { usePortfolio, useReportingPermissions } from './hooks';
import { plural } from './labels';
import { reportingPaths } from './paths';
import { useGestionNavigation } from '../locataires/kit';
import { todayIso } from '../locataires/kit/dates';

const todayText = (): string => {
  const text = new Intl.DateTimeFormat('fr-FR', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' }).format(new Date(`${todayIso()}T12:00:00Z`));
  return text.charAt(0).toUpperCase() + text.slice(1);
};

export function AgencyHomePage() {
  const { Link } = useGestionNavigation();
  const shell = useShellData();
  const permissions = useReportingPermissions();
  const portfolio = usePortfolio();
  const firstName = shell.data?.user.firstName;
  const summary = portfolio.data
    ? `${plural(portfolio.data.mandants, 'mandant', 'mandants')}, ${plural(portfolio.data.units, 'lot sous mandat', 'lots sous mandat')}`
    : undefined;
  const subtitle = shell.data ? [shell.data.workspace.name, todayText(), summary].filter(Boolean).join(' · ') : ' ';

  return (
    <>
      <PageHeader
        title={firstName ? `Bonjour ${firstName}` : 'Bonjour'}
        subtitle={subtitle}
        actions={
          permissions.agency ? (
            <>
              <Button variant="secondary" asChild>
                <Link href={reportingPaths.generate}>
                  <Icon icon={ScrollText} />
                  Générer les comptes rendus
                </Link>
              </Button>
              {permissions.createMandate ? (
                <Button asChild>
                  <Link href={reportingPaths.mandateNew}>
                    <Icon icon={Plus} />
                    Nouveau mandat
                  </Link>
                </Button>
              ) : null}
            </>
          ) : undefined
        }
      />
      <CertificateBanner />
      <KpiGrid>
        <RentKpi />
        <FeesKpi />
        <PayoutsKpi />
        <ArrearsKpi />
      </KpiGrid>
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <AgencyPayoutsPanel />
        <ConformityPanel />
      </div>
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-2">
        <RenewalsPanel />
        <ArrearsByMandantPanel />
      </div>
    </>
  );
}
