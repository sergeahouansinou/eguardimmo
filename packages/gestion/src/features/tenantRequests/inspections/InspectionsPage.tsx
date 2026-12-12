'use client';

import { Badge, Button, Card, Icon, Select, Tab, TabList, TabPanel, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, Tabs } from '@eguardimmo/ui';
import { Download, Plus } from 'lucide-react';
import { useState } from 'react';
import { CursorPager, useCursorPages } from '../../finances/rent/CursorPager';
import { LinkButton, ListLoading, LoadError, NoRows, PageHeader, SearchInput, useGestionNavigation, useNotify } from '../../locataires/kit';
import { downloadCsv, toCsv } from '../../locataires/kit/csv';
import { formatDateFr } from '../../locataires/kit/dates';
import { links } from '../../locataires/kit/links';
import { RoleGate, canManage } from '../shared/access';
import { useLeaseSearch } from '../shared/hooks';
import { tenantRequestsPaths } from '../shared/paths';
import { useInspections } from './hooks';
import { CSV_HEADERS, SEGMENTS, csvRow, inSegment, matchesInspection } from './inspectionList';
import type { SegmentId } from './inspectionList';
import { kindShort, performerLabel, publicationBadge } from './model';

const CRUMBS = [{ label: 'Baux', href: '/baux' }, { label: 'États des lieux' }];

export function InspectionsPage() {
  return (
    <RoleGate allowed={canManage} title="États des lieux" crumbs={CRUMBS} message="Les états des lieux sont réservés au propriétaire, à l’administrateur et au gestionnaire de l’organisation.">
      <InspectionsContent />
    </RoleGate>
  );
}

function InspectionsContent() {
  const { search, push } = useGestionNavigation();
  const leaseId = search.get('bail');
  const leases = useLeaseSearch('');
  const options = (leases.data ?? []).map((lease) => ({
    value: lease.id,
    label: `${lease.reference}${lease.tenants.length > 0 ? ` · ${lease.tenants.map((tenant) => tenant.name).join(', ')}` : ''}`,
  }));

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, ...CRUMBS]}
        title="États des lieux"
        subtitle="États des lieux d’entrée et de sortie, enregistrés en PDF avec leurs signataires, puis publiés au locataire qui peut y ajouter des remarques."
        actions={leaseId === null ? null : <LinkButton href={tenantRequestsPaths.inspectionNew(leaseId)} variant="primary" icon={Plus}>Nouvel état des lieux</LinkButton>}
      />
      <Card role="region" aria-label="États des lieux du bail" className="gap-3">
        <div className="grid grid-cols-1 items-end gap-2 sm:grid-cols-2 lg:grid-cols-3">
          <Select
            label="Bail"
            placeholder="Choisir un bail, ex. : BL-2026-0042"
            options={options}
            value={leaseId ?? ''}
            searchable
            searchPlaceholder="Rechercher un bail ou un locataire"
            emptyLabel="Aucun bail trouvé"
            onValueChange={(value) => { push(tenantRequestsPaths.inspectionsOf(value)); }}
          />
        </div>
        {leaseId === null ? <NoRows>Choisissez un bail pour voir ses états des lieux.</NoRows> : <InspectionsTable key={leaseId} leaseId={leaseId} />}
      </Card>
    </>
  );
}

function InspectionsTable({ leaseId }: { leaseId: string }) {
  const { Link } = useGestionNavigation();
  const pages = useCursorPages();
  const inspections = useInspections(leaseId, pages.cursor);
  const notify = useNotify();
  const [segment, setSegment] = useState<SegmentId>('tous');
  const [query, setQuery] = useState('');
  if (inspections.isPending) return <ListLoading label="Chargement des états des lieux" />;
  if (inspections.isError || inspections.data === undefined) return <LoadError title="Impossible de charger les états des lieux" />;
  if (inspections.data.items.length === 0) return <NoRows>Aucun état des lieux pour ce bail. Enregistrez celui d’entrée dès la remise des clés.</NoRows>;

  const items = inspections.data.items;
  const visible = items.filter((inspection) => inSegment(inspection, segment) && matchesInspection(inspection, query));
  const exportCsv = () => {
    downloadCsv('etats-des-lieux.csv', toCsv(CSV_HEADERS, visible.map(csvRow)));
    notify({ title: 'Export prêt', description: `${String(visible.length)} ${visible.length > 1 ? 'états des lieux exportés' : 'état des lieux exporté'} dans etats-des-lieux.csv.` });
  };

  return (
    <>
      <Tabs value={segment} defaultValue="tous" onValueChange={(value) => { setSegment(SEGMENTS.find((entry) => entry.id === value)?.id ?? 'tous'); }}>
        <TabList aria-label="Filtrer les états des lieux">
          {SEGMENTS.map((entry) => (
            <Tab key={entry.id} value={entry.id} count={items.filter((inspection) => inSegment(inspection, entry.id)).length}>{entry.label}</Tab>
          ))}
        </TabList>
        <TabPanel value={segment} className="flex flex-col gap-3 pt-1">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <SearchInput label="Rechercher un état des lieux" placeholder="Type, date, signataire, ex. : Entrée" value={query} onValueChange={setQuery} />
            <Button variant="secondary" onClick={exportCsv} disabled={visible.length === 0}>
              <Icon icon={Download} />
              Exporter
            </Button>
          </div>
          {visible.length === 0 ? <NoRows>Aucun état des lieux ne correspond à ces filtres.</NoRows> : null}
          {visible.length > 0 ? (
            <Table aria-label="États des lieux du bail">
              <TableHead>
                <TableRow>
                  <TableHeaderCell>Type</TableHeaderCell>
                  <TableHeaderCell>Date</TableHeaderCell>
                  <TableHeaderCell>Réalisé par</TableHeaderCell>
                  <TableHeaderCell>Signataires</TableHeaderCell>
                  <TableHeaderCell>État</TableHeaderCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {visible.map((inspection) => {
                  const badge = publicationBadge(inspection);
                  return (
                    <TableRow key={inspection.id}>
                      <TableCell>
                        <Link href={tenantRequestsPaths.inspection(inspection.id)} className="font-medium text-action-on-subtle underline-offset-2 hover:underline">{kindShort[inspection.kind]}</Link>
                      </TableCell>
                      <TableCell>{formatDateFr(inspection.performedOn)}</TableCell>
                      <TableCell>{performerLabel[inspection.performedBy]}</TableCell>
                      <TableCell>{String(inspection.signatories.length)}</TableCell>
                      <TableCell><Badge tone={badge.tone}>{badge.label}</Badge></TableCell>
                    </TableRow>
                  );
                })}
              </TableBody>
            </Table>
          ) : null}
        </TabPanel>
      </Tabs>
      <CursorPager pages={pages} nextCursor={inspections.data.nextCursor} label="Pagination des états des lieux" />
    </>
  );
}
