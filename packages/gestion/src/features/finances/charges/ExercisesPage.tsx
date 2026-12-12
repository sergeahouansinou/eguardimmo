'use client';

import { Badge, Button, Card, Icon, Select, Tab, TabList, TabPanel, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, Tabs } from '@eguardimmo/ui';
import { Download, Plus } from 'lucide-react';
import { useState } from 'react';
import { downloadCsv } from '../csv';
import { CursorPager, useCursorPages } from '../rent/CursorPager';
import { useChargesPermissions, useExercises } from './hooks';
import { exerciseStatusBadge } from './labels';
import { EXERCISE_STATUSES } from './model';
import type { Exercise, ExerciseQuery } from './model';
import { ChargesGate, ChargesSections } from './parts/ChargesGate';
import { usePropertyLabels } from './parts/choices';
import { chargesPaths } from './paths';
import { LinkButton, ListLoading, LoadError, NoRows, PageHeader, useGestionNavigation } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { links } from '../../locataires/kit/links';

const ALL = '';
const statusTabs: readonly { id: string; label: string; status: string }[] = [
  { id: 'toutes', label: 'Toutes', status: ALL },
  { id: 'brouillons', label: 'Brouillons', status: 'draft' },
  { id: 'envoyees', label: 'Envoyées', status: 'issued' },
];

export function ExercisesPage() {
  return (
    <ChargesGate>
      <ExercisesContent />
    </ChargesGate>
  );
}

function ExercisesContent() {
  const permissions = useChargesPermissions();
  const pages = useCursorPages();
  const [propertyId, setPropertyId] = useState(ALL);
  const [status, setStatus] = useState(ALL);
  const properties = usePropertyLabels();
  const query: ExerciseQuery = { cursor: pages.cursor, propertyId: propertyId === ALL ? null : propertyId, status: EXERCISE_STATUSES.find((value) => value === status) ?? null };
  const exercises = useExercises(query);
  const pickStatus = (value: string) => {
    setStatus(value);
    pages.reset();
  };
  const activeTab = statusTabs.find((tab) => tab.status === status)?.id ?? '';
  const exportPage = (rows: readonly Exercise[]) => {
    downloadCsv('regularisations-charges.csv', [
      ['Début de période', 'Fin de période (exclue)', 'Bien', 'Statut', 'Émis le'],
      ...rows.map((exercise) => [exercise.periodStart, exercise.periodEnd, properties.nameOf(exercise.propertyId), exerciseStatusBadge[exercise.status].label, exercise.issuedAt ?? '']),
    ]);
  };
  const loaded = exercises.data?.items ?? [];

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, { label: 'Finances' }, { label: 'Régularisation des charges' }]}
        title="Régularisation des charges"
        subtitle="Comparez les provisions versées aux charges réelles, puis envoyez le décompte à chaque locataire."
        actions={
          <>
            {permissions.export && loaded.length > 0 ? (
              <Button variant="secondary" onClick={() => { exportPage(loaded); }}>
                <Icon icon={Download} />
                Exporter la page en CSV
              </Button>
            ) : null}
            {permissions.write ? <LinkButton href={chargesPaths.exerciseNew} variant="primary" icon={Plus}>Nouvelle régularisation</LinkButton> : null}
          </>
        }
      />
      <ChargesSections current="exercises" />
      <Card role="region" aria-label="Liste des exercices" className="gap-3">
        <Tabs value={activeTab} defaultValue="toutes" onValueChange={(id) => { pickStatus(statusTabs.find((tab) => tab.id === id)?.status ?? ALL); }}>
          <TabList aria-label="Statut des régularisations">
            {statusTabs.map((tab) => (
              <Tab key={tab.id} value={tab.id}>{tab.label}</Tab>
            ))}
          </TabList>
          <TabPanel value={activeTab} className="flex flex-col gap-3 pt-1">
            <div className="grid grid-cols-1 items-end gap-2 sm:grid-cols-2 lg:grid-cols-4">
              <Select label="Bien" placeholder="Tous les biens" options={[{ value: ALL, label: 'Tous les biens' }, ...properties.options]} value={propertyId} onValueChange={(value) => { setPropertyId(value); pages.reset(); }} searchable />
              <Select label="Statut" placeholder="Tous les statuts" options={[{ value: ALL, label: 'Tous les statuts' }, ...EXERCISE_STATUSES.map((value) => ({ value, label: exerciseStatusBadge[value].label }))]} value={status} onValueChange={pickStatus} />
            </div>
            <ExercisesTable exercises={exercises} query={query} pages={pages} propertyName={properties.nameOf} />
          </TabPanel>
        </Tabs>
      </Card>
    </>
  );
}

function ExercisesTable({ exercises, query, pages, propertyName }: { exercises: ReturnType<typeof useExercises>; query: ExerciseQuery; pages: ReturnType<typeof useCursorPages>; propertyName: (id: string) => string }) {
  const { Link } = useGestionNavigation();
  if (exercises.isPending) return <ListLoading label="Chargement des exercices" />;
  if (exercises.isError || exercises.data === undefined) return <LoadError title="Impossible de charger les exercices" />;
  if (exercises.data.items.length === 0) return <NoRows>{query.propertyId !== null || query.status !== null ? 'Aucun exercice ne correspond à ces filtres.' : 'Aucun exercice. Créez le premier pour régulariser les charges d’un immeuble.'}</NoRows>;

  return (
    <>
      <Table aria-label="Exercices de charges">
        <TableHead>
          <TableRow>
            <TableHeaderCell>Période</TableHeaderCell>
            <TableHeaderCell>Bien</TableHeaderCell>
            <TableHeaderCell>Statut</TableHeaderCell>
            <TableHeaderCell>Émis le</TableHeaderCell>
          </TableRow>
        </TableHead>
        <TableBody>
          {exercises.data.items.map((exercise) => {
            const badge = exerciseStatusBadge[exercise.status];
            return (
              <TableRow key={exercise.id}>
                <TableCell>
                  <Link href={chargesPaths.exercise(exercise.id)} className="font-medium text-action-on-subtle underline-offset-2 hover:underline">{`${formatDateFr(exercise.periodStart)} au ${formatDateFr(exercise.periodEnd)} (exclu)`}</Link>
                </TableCell>
                <TableCell>{propertyName(exercise.propertyId)}</TableCell>
                <TableCell><Badge tone={badge.tone}>{badge.label}</Badge></TableCell>
                <TableCell>{formatDateFr(exercise.issuedAt)}</TableCell>
              </TableRow>
            );
          })}
        </TableBody>
      </Table>
      <CursorPager pages={pages} nextCursor={exercises.data.nextCursor} label="Pagination des exercices" />
    </>
  );
}
