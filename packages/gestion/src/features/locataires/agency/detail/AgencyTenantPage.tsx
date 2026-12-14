'use client';

import { Badge, Tab, TabList, TabPanel, Tabs } from '@eguardimmo/ui';
import { useState } from 'react';
import type { ReactNode } from 'react';
import { formatMoney } from '../../../../format/money';
import type { DebtorAccount } from '../../../finances/recovery/debtModel';
import { useDebtorAccount } from '../../../finances/recovery/hooks';
import { useRentPermissions } from '../../../finances/rent/hooks';
import { LeaseBalances } from '../../../finances/rent/LeaseBalances';
import { TenantContactUpdates } from '../../../tenantRequests/sections';
import { SectionCard } from '../../kit/ItemRow';
import { PageHeader } from '../../kit/PageHeader';
import { useGestionNavigation } from '../../kit/navigation';
import { ListLoading, LoadError, NotFoundPanel } from '../../kit/states';
import { locatairesPaths } from '../../paths';
import type { TenantDetail } from '../api/schemas';
import { useTenantDetail } from '../hooks';
import { ActivityCard } from './ActivityCard';
import { ContactCard } from './ContactCard';
import { DetailHeader, tenantLead } from './DetailHeader';
import { DebtBanner, DetailKpis } from './DetailSummary';
import { DocumentsCard } from './DocumentsCard';
import { GuarantorsCard, LeasesCard } from './LeasesCard';
import { MessagesCard } from './MessagesCard';
import { PaymentsCard } from './PaymentsCard';

const CRUMB = { label: 'Locataires', href: locatairesPaths.list };
const OVERVIEW_DOCUMENTS = 3;
const OVERVIEW_MESSAGES = 3;

export function AgencyTenantPage({ id }: { id: string }) {
  const query = useTenantDetail(id);
  if (query.isError) {
    return (
      <>
        <PageHeader crumbs={[CRUMB, { label: 'Fiche locataire' }]} title="Fiche locataire" />
        <LoadError title="La fiche n’a pas pu être chargée" />
      </>
    );
  }
  if (query.data === null) {
    return (
      <>
        <PageHeader crumbs={[CRUMB, { label: 'Introuvable' }]} title="Locataire introuvable" />
        <NotFoundPanel title="Ce locataire n’existe pas" description="Il a peut-être été supprimé ou le lien est incorrect." backHref={locatairesPaths.list} backLabel="Retour aux locataires" />
      </>
    );
  }
  if (!query.data) {
    return (
      <>
        <PageHeader crumbs={[CRUMB, { label: 'Fiche locataire' }]} title="Fiche locataire" />
        <ListLoading label="Chargement de la fiche locataire" />
      </>
    );
  }
  return <TenantSheet tenant={query.data} />;
}

function TenantSheet({ tenant }: { tenant: TenantDetail }) {
  const navigation = useGestionNavigation();
  const hasAccountTab = navigation.tenantAccountPage !== undefined;
  const [tab, setTab] = useState(() => (hasAccountTab && navigation.search.get('onglet') === 'compte' ? 'compte' : 'apercu'));
  const account = useDebtorAccount(tenant.id);

  const sections = (accountExtra?: ReactNode) => (
    <TabList aria-label="Sections de la fiche locataire">
      <Tab value="apercu">Vue d’ensemble</Tab>
      <Tab value="baux" count={tenant.counts.leases}>Baux</Tab>
      {hasAccountTab ? <Tab value="compte">Compte et dette{accountExtra}</Tab> : null}
      <Tab value="paiements">Paiements</Tab>
      <Tab value="documents" count={tenant.counts.documents}>Documents</Tab>
      <Tab value="messages" count={tenant.counts.messages}>Messages</Tab>
    </TabList>
  );

  if (tab === 'compte' && navigation.tenantAccountPage) {
    return (
      <>
        {navigation.tenantAccountPage({
          partyId: tenant.id,
          partyName: tenant.display_name,
          lead: tenantLead(tenant),
          frame: (content, tabExtra) => (
            <Tabs value="compte" onValueChange={setTab} defaultValue="compte">
              {sections(tabExtra)}
              <TabPanel value="compte" className="pt-2">{content}</TabPanel>
            </Tabs>
          ),
        })}
      </>
    );
  }

  return (
    <div className="flex min-w-0 flex-col gap-3.5">
      <DetailHeader tenant={tenant} account={account.data} />
      <Overdue tenant={tenant} account={account.data} onSeeAccount={hasAccountTab ? () => { setTab('compte'); } : undefined} />
      <Tabs value={tab} onValueChange={setTab} defaultValue="apercu">
        {sections(tenant.debt ? <Badge tone="danger">{formatMoney(tenant.debt.amount.amount, tenant.debt.amount.currency)}</Badge> : null)}
        <TabPanel value={tab} className="flex min-w-0 flex-col gap-3 pt-2">
          {tab === 'apercu' ? <Overview tenant={tenant} account={account.data} accountFailed={account.isError} onTab={setTab} /> : null}
          {tab === 'baux' ? (
            <>
              <LeasesCard tenant={tenant} />
              <GuarantorsCard tenant={tenant} />
            </>
          ) : null}
          {tab === 'paiements' ? <Balances tenant={tenant} /> : null}
          {tab === 'documents' ? <DocumentsCard tenant={tenant} /> : null}
          {tab === 'messages' ? <MessagesCard tenant={tenant} /> : null}
        </TabPanel>
      </Tabs>
    </div>
  );
}

function Overdue({ tenant, account, onSeeAccount }: { tenant: TenantDetail; account: DebtorAccount | undefined; onSeeAccount: (() => void) | undefined }) {
  const canRecordPayment = useRentPermissions().recordPayment;
  const lease = account?.leases.find((entry) => entry.outstanding.amount > 0);
  return <DebtBanner tenant={tenant} account={lease} onSeeAccount={onSeeAccount} canRecordPayment={canRecordPayment} />;
}

function Balances({ tenant }: { tenant: TenantDetail }) {
  return (
    <SectionCard id="loc-soldes" title="Soldes des baux">
      {tenant.leases.length === 0 ? (
        <p className="py-3 text-body text-fg-subtle">Aucun bail pour ce locataire.</p>
      ) : (
        <LeaseBalances leases={tenant.leases.map((lease) => ({ id: lease.id, label: lease.unit?.reference ?? lease.reference }))} />
      )}
    </SectionCard>
  );
}

function Overview({ tenant, account, accountFailed, onTab }: { tenant: TenantDetail; account: DebtorAccount | undefined; accountFailed: boolean; onTab: (tab: string) => void }) {
  const canRecordPayment = useRentPermissions().recordPayment;
  return (
    <>
      <DetailKpis tenant={tenant} />
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        {tenant.lease ? (
          <PaymentsCard tenant={tenant} leaseId={tenant.lease.id} canRecordPayment={canRecordPayment} onSeeAll={() => { onTab('paiements'); }} />
        ) : (
          <SectionCard id="loc-paiements" title="Derniers paiements">
            <p className="py-3 text-body text-fg-subtle">Aucun bail pour ce locataire.</p>
          </SectionCard>
        )}
        <div className="flex min-w-0 flex-col gap-3">
          <ContactCard tenant={tenant} />
          <TenantContactUpdates partyId={tenant.id} />
        </div>
      </div>
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-2">
        <ActivityCard account={account} isError={accountFailed} />
        <DocumentsCard tenant={tenant} limit={OVERVIEW_DOCUMENTS} onSeeAll={() => { onTab('documents'); }} />
      </div>
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-2">
        <LeasesCard tenant={tenant} onSeeAll={() => { onTab('baux'); }} />
        <MessagesCard tenant={tenant} limit={OVERVIEW_MESSAGES} onSeeAll={() => { onTab('messages'); }} />
      </div>
      <GuarantorsCard tenant={tenant} />
    </>
  );
}
