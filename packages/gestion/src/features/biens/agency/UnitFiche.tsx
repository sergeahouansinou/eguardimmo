'use client';

import { Badge, Button, ConfirmDialog, Icon, PageHeader, Tab, TabList, TabPanel, Tabs } from '@eguardimmo/ui';
import { CreditCard, Pencil } from 'lucide-react';
import { useState } from 'react';
import type { ReactNode } from 'react';
import { journalAccess } from '../../activity/access';
import { ActivityEntityHistory } from '../../activity/ActivityEntityHistory';
import { useRoleMatrix } from '../../orgapi/hooks';
import { FicheSkeleton } from '../components/FicheHeader';
import { NotFoundPanel } from '../components/NotFoundPanel';
import { ErrorPanel } from '../components/QueryState';
import { RowActions } from '../components/RowActions';
import type { ActionItem } from '../components/RowActions';
import { useBiensEnvironment } from '../environment';
import { useCommand } from '../hooks/useCommand';
import { biensPaths, externalPaths } from '../paths';
import type { PortfolioUnit } from './api/schemas';
import { FicheTabContext, TAB_BY_SECTION } from './fichePanels';
import type { FicheTab } from './fichePanels';
import { addressLine, occupancyPill, rentPill, unitSummary } from './format';
import { usePortfolioUnit } from './hooks';
import { PhotoMosaic } from './PhotoMosaic';
import { mandateHref, paymentHref } from './rowMenu';
import { UnitDocuments } from './UnitDocuments';
import { AllInterventions } from './UnitInterventions';
import { AllPayments } from './UnitPayments';
import { AgencyUnitSummary } from './UnitSummary';

function menuItems(detail: PortfolioUnit, onArchive: () => void): ActionItem[] {
  const { unit, mandate, lease } = detail;
  return [
    { id: 'property', label: 'Voir l’immeuble', href: biensPaths.immeuble(unit.property.id) },
    ...(mandate ? [{ id: 'mandate', label: 'Voir le mandat', href: mandateHref(mandate.id) }] : []),
    ...(lease ? [{ id: 'lease', label: 'Voir le bail', href: externalPaths.lease(lease.id) }] : [{ id: 'new-lease', label: 'Créer un bail', href: externalPaths.newLease(unit.id) }]),
    { id: 'characteristics', label: 'Caractéristiques détaillées', href: biensPaths.lot(unit.id, 'caracteristiques') },
    { id: 'lettings', label: 'Historique des locations', href: biensPaths.lot(unit.id, 'locations') },
    { id: 'intervention', label: 'Créer une intervention', href: '/interventions/nouvelle' },
    ...(unit.is_archived ? [] : [{ id: 'archive', label: 'Archiver', separatorBefore: true, onSelect: onArchive }]),
  ];
}

function Actions({ detail }: { detail: PortfolioUnit }) {
  const { Link, push, mandat } = useBiensEnvironment();
  const [archiving, setArchiving] = useState(false);
  const { unit, lease, tenants } = detail;
  const archive = useCommand((source, id: string) => source.setLotsArchived([id], true), {
    success: () => 'Bien archivé',
    onDone: () => { push(biensPaths.lots); },
  });
  const [tenant] = tenants;
  return (
    <>
      <Button variant="secondary" asChild>
        <Link href={biensPaths.editLot(unit.id)}>
          <Icon icon={Pencil} />
          Modifier
        </Link>
      </Button>
      {tenant && lease
        ? mandat?.writeToTenant?.({
            partyId: tenant.id,
            partyName: tenant.display_name,
            leases: [{ id: lease.id, label: `${unit.reference} · bail ${lease.reference}` }],
            defaultLeaseId: lease.id,
            label: 'Écrire au locataire',
          })
        : null}
      {lease ? (
        <Button asChild>
          <Link href={paymentHref(lease.id)}>
            <Icon icon={CreditCard} />
            Enregistrer un paiement
          </Link>
        </Button>
      ) : null}
      <RowActions name={unit.reference} label="Plus d’actions sur le bien" items={menuItems(detail, () => { setArchiving(true); })} />
      <ConfirmDialog
        open={archiving}
        onOpenChange={setArchiving}
        title="Archiver ce bien ?"
        description={`${unit.reference} sera retiré de la liste des biens. La restauration se fait depuis « Lots archivés ».`}
        confirmLabel="Archiver"
        loading={archive.isPending}
        onConfirm={() => { archive.execute(unit.id); }}
      />
    </>
  );
}

function Header({ detail }: { detail: PortfolioUnit }) {
  const { Link } = useBiensEnvironment();
  const { unit, mandate } = detail;
  const occupancy = occupancyPill(detail);
  const rent = rentPill(detail);
  const owner = mandate ? ` · ${mandate.mandant.display_name}, mandat ${mandate.reference}` : ' · sans mandat en cours';
  return (
    <PageHeader
      Link={Link}
      breadcrumb={[{ label: 'Biens sous mandat', href: biensPaths.lots }, { label: unit.reference }]}
      title={
        <>
          {unit.reference}
          <Badge tone={occupancy.tone}>{occupancy.label}</Badge>
          {rent ? <Badge tone={rent.tone}>{rent.label}</Badge> : null}
          {unit.is_archived ? <Badge tone="neutral">Archivé</Badge> : null}
        </>
      }
      subtitle={`${unitSummary(detail)} · ${addressLine(detail)}${owner}`}
      actions={<Actions detail={detail} />}
    />
  );
}

function Panels({ detail, section, pathname, summary }: { detail: PortfolioUnit; section: string; pathname: string; summary: ReactNode }) {
  const matrix = useRoleMatrix();
  const history = matrix.data !== undefined && journalAccess(matrix.data) !== 'none';
  const [picked, setPicked] = useState<{ pathname: string; tab: FicheTab } | null>(null);
  const tab = picked?.pathname === pathname ? picked.tab : (TAB_BY_SECTION[section] ?? 'summary');
  const select = (next: FicheTab) => { setPicked({ pathname, tab: next }); };
  const { unit, lease, counts } = detail;
  const tabs: readonly { value: FicheTab; label: string; count?: number }[] = [
    { value: 'summary', label: 'Résumé' },
    { value: 'payments', label: 'Encaissements', count: counts.payments },
    { value: 'documents', label: 'Documents', count: counts.documents },
    { value: 'interventions', label: 'Interventions', count: counts.interventions },
    ...(history ? [{ value: 'history' as const, label: 'Historique' }] : []),
  ];
  return (
    <FicheTabContext value={select}>
      <Tabs value={tab} defaultValue="summary" onValueChange={(next) => { select(tabs.find((item) => item.value === next)?.value ?? 'summary'); }}>
        <TabList aria-label="Sections du bien">
          {tabs.map((item) => (
            <Tab key={item.value} value={item.value} {...(item.count === undefined ? {} : { count: item.count })}>
              {item.label}
            </Tab>
          ))}
        </TabList>
        <TabPanel value="summary">{section === '' ? summary : <AgencyUnitSummary id={unit.id} />}</TabPanel>
        <TabPanel value="payments">
          <div className="flex min-w-0 flex-col gap-2">
            {lease?.is_main_unit ? (
              <AllPayments leaseId={lease.id} />
            ) : (
              <p className="text-body text-fg-muted">{lease ? 'Les encaissements de ce bail sont suivis sur le lot principal.' : 'Aucun bail en cours sur ce bien.'}</p>
            )}
          </div>
        </TabPanel>
        <TabPanel value="documents" className="flex min-w-0 flex-col gap-2">
          <UnitDocuments unitId={unit.id} />
        </TabPanel>
        <TabPanel value="interventions" className="flex min-w-0 flex-col gap-2">
          <AllInterventions unitId={unit.id} />
        </TabPanel>
        {history ? (
          <TabPanel value="history">
            <ActivityEntityHistory subjectType="unit" subjectId={unit.id} />
          </TabPanel>
        ) : null}
      </Tabs>
    </FicheTabContext>
  );
}

export function AgencyUnitFiche({ id, children }: { id: string; children: ReactNode }) {
  const { pathname } = useBiensEnvironment();
  const query = usePortfolioUnit(id);

  if (query.isError) return <ErrorPanel title="La fiche du bien n’a pas pu être chargée" onRetry={query.refetch} />;
  if (query.data === undefined) return <FicheSkeleton label="Chargement de la fiche du bien" />;
  if (query.data === null) return <NotFoundPanel title="Bien introuvable" backHref={biensPaths.lots} backLabel="Retour aux biens" />;

  const detail = query.data;
  const section = pathname.slice(biensPaths.lot(id).length).replace(/^\//, '');
  return (
    <div className="flex min-w-0 flex-col gap-4">
      <Header detail={detail} />
      <PhotoMosaic unitId={id} />
      {Object.hasOwn(TAB_BY_SECTION, section) ? <Panels detail={detail} section={section} pathname={pathname} summary={children} /> : children}
    </div>
  );
}
