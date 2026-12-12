'use client';

import { Badge, Button, Card, Checkbox, DateRangeField, EmptyState, Select, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { ClipboardList, Plus, Users } from 'lucide-react';
import { useState } from 'react';
import { useDebounced } from '../finances/invoicing/useDebounced';
import { CursorPager, useCursorPages } from '../finances/rent/CursorPager';
import { LinkButton, ListLoading, LoadError, PageHeader, SearchInput, useGestionNavigation } from '../locataires/kit';
import { addDays, formatDateFr } from '../locataires/kit/dates';
import { links } from '../locataires/kit/links';
import { useInterventions, useMaintenancePermissions, useSupplierChoices } from './hooks';
import { MaintenanceGate } from './MaintenanceGate';
import { ORIGINS, PRIORITIES, INTERVENTION_STATUSES } from './model';
import type { Intervention, InterventionStatus, Origin, Priority } from './model';
import { originLabel, priorityBadge, statusBadge } from './labels';
import { maintenancePaths } from './paths';

const ALL = 'toutes';
const statusOptions = [{ value: ALL, label: 'Tous les statuts' }, ...INTERVENTION_STATUSES.map((status) => ({ value: status, label: statusBadge[status].label }))];
const priorityOptions = [{ value: ALL, label: 'Toutes les priorités' }, ...PRIORITIES.map((priority) => ({ value: priority, label: priorityBadge[priority].label }))];
const originOptions = [{ value: ALL, label: 'Toutes les origines' }, ...ORIGINS.map((origin) => ({ value: origin, label: originLabel[origin] }))];
const dueRangeError = 'La date de fin doit être postérieure ou égale au début.';
const isStatus = (value: string): value is InterventionStatus => INTERVENTION_STATUSES.some((status) => status === value);
const isPriority = (value: string): value is Priority => PRIORITIES.some((priority) => priority === value);
const isOrigin = (value: string): value is Origin => ORIGINS.some((origin) => origin === value);

export function InterventionsPage() {
  return (
    <MaintenanceGate>
      <InterventionsList />
    </MaintenanceGate>
  );
}

function InterventionsList() {
  const permissions = useMaintenancePermissions();
  const pages = useCursorPages();
  const [status, setStatus] = useState(ALL);
  const [priority, setPriority] = useState(ALL);
  const [origin, setOrigin] = useState(ALL);
  const [supplier, setSupplier] = useState(ALL);
  const [dueFrom, setDueFrom] = useState('');
  const [dueTo, setDueTo] = useState('');
  const [overdue, setOverdue] = useState(false);
  const [text, setText] = useState('');
  const searched = useDebounced(text.trim(), 300);
  const suppliers = useSupplierChoices();
  const invalidRange = dueFrom !== '' && dueTo !== '' && dueTo < dueFrom;
  const query = {
    cursor: pages.cursor,
    status: isStatus(status) ? status : undefined,
    priority: isPriority(priority) ? priority : undefined,
    origin: isOrigin(origin) ? origin : undefined,
    overdue: overdue ? true : undefined,
    supplierPartyId: supplier === ALL ? undefined : supplier,
    dueFrom: dueFrom === '' || invalidRange ? undefined : dueFrom,
    dueTo: dueTo === '' || invalidRange ? undefined : addDays(dueTo, 1),
    search: searched === '' ? undefined : searched,
  };
  const interventions = useInterventions(query);
  const rows = interventions.data?.items ?? [];
  const filtered = status !== ALL || priority !== ALL || origin !== ALL || supplier !== ALL || dueFrom !== '' || dueTo !== '' || overdue || searched !== '';
  const changed = <T,>(set: (value: T) => void) => (value: T) => { set(value); pages.reset(); };

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, { label: 'Interventions' }]}
        title="Interventions"
        subtitle="Travaux et dépannages dans les biens sous mandat."
        actions={
          <>
            <LinkButton href={maintenancePaths.suppliers} icon={Users}>Prestataires</LinkButton>
            {permissions.write ? <LinkButton href={maintenancePaths.newIntervention} variant="primary" icon={Plus}>Nouvelle intervention</LinkButton> : null}
          </>
        }
      />
      <Card role="region" aria-label="Interventions" className="gap-3">
        <div className="grid grid-cols-1 items-end gap-2 sm:grid-cols-2 lg:grid-cols-3">
          <Select label="Statut" hideLabel placeholder="Statut" value={status} onValueChange={changed(setStatus)} options={statusOptions} />
          <Select label="Priorité" hideLabel placeholder="Priorité" value={priority} onValueChange={changed(setPriority)} options={priorityOptions} />
          <Select label="Origine" hideLabel placeholder="Origine" value={origin} onValueChange={changed(setOrigin)} options={originOptions} />
          <SearchInput label="Rechercher une intervention" placeholder="Sujet ou référence" value={text} onValueChange={changed(setText)} />
          <Select
            label="Intervenant"
            hideLabel
            placeholder={suppliers.isError ? 'Intervenants indisponibles' : 'Intervenant'}
            value={supplier}
            onValueChange={changed(setSupplier)}
            options={[{ value: ALL, label: 'Tous les intervenants' }, ...(suppliers.data ?? []).map((choice) => ({ value: choice.id, label: choice.name }))]}
            disabled={suppliers.isError}
            searchable
          />
          <Checkbox label="En retard seulement" checked={overdue} onChange={(event) => { changed(setOverdue)(event.target.checked); }} />
        </div>
        <DateRangeField
          legend="Échéance"
          from={dueFrom}
          to={dueTo}
          onFromChange={changed(setDueFrom)}
          onToChange={changed(setDueTo)}
          error={invalidRange ? dueRangeError : undefined}
          hint="Inclut les interventions dont un passage est prévu sur la période."
          className="max-w-md"
        />
        {interventions.isError ? <LoadError title={interventions.error?.message ?? 'Les interventions n’ont pas pu être chargées'} /> : null}
        {interventions.isPending && !interventions.isError ? <ListLoading label="Chargement des interventions" /> : null}
        {interventions.data && rows.length === 0 ? (
          <EmptyState icon={ClipboardList} title="Aucune intervention" description={filtered ? 'Aucune intervention ne correspond à ces filtres.' : 'Les signalements des locataires et vos demandes apparaissent ici.'}>
            {permissions.write && !filtered ? <LinkButton href={maintenancePaths.newIntervention} variant="primary" icon={Plus}>Créer une intervention</LinkButton> : null}
          </EmptyState>
        ) : null}
        {rows.length > 0 ? (
          <Table aria-label="Interventions">
            <TableHead>
              <TableRow>
                <TableHeaderCell>Référence</TableHeaderCell>
                <TableHeaderCell>Sujet</TableHeaderCell>
                <TableHeaderCell>Bien</TableHeaderCell>
                <TableHeaderCell>Intervenant</TableHeaderCell>
                <TableHeaderCell>Échéance</TableHeaderCell>
                <TableHeaderCell>Priorité</TableHeaderCell>
                <TableHeaderCell>État</TableHeaderCell>
                <TableHeaderCell>Actions</TableHeaderCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {rows.map((row) => <InterventionRow key={row.id} row={row} />)}
            </TableBody>
          </Table>
        ) : null}
        <CursorPager pages={pages} nextCursor={interventions.data?.nextCursor ?? null} label="Pagination des interventions" />
      </Card>
    </>
  );
}

function InterventionRow({ row }: { row: Intervention }) {
  const { Link } = useGestionNavigation();
  return (
    <TableRow>
      <TableCell>{row.reference}</TableCell>
      <TableCell strong>
        <Link href={maintenancePaths.intervention(row.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{row.title}</Link>
      </TableCell>
      <TableCell>{row.unit?.reference ?? '—'}</TableCell>
      <TableCell>{row.supplier?.name ?? '—'}</TableCell>
      <TableCell>{formatDateFr(row.dueOn)}</TableCell>
      <TableCell><Badge tone={priorityBadge[row.priority].tone}>{priorityBadge[row.priority].label}</Badge></TableCell>
      <TableCell><Badge tone={statusBadge[row.status].tone}>{statusBadge[row.status].label}</Badge></TableCell>
      <TableCell>
        <Button variant="link" size="sm" asChild>
          <Link href={maintenancePaths.intervention(row.id)} aria-label={`Ouvrir l’intervention ${row.title}`}>Ouvrir</Link>
        </Button>
      </TableCell>
    </TableRow>
  );
}
