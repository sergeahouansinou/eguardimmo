'use client';

import { Alert, Button, Icon, ListCard, PageHeader, SegmentedControl } from '@eguardimmo/ui';
import { useQueryClient } from '@tanstack/react-query';
import { ChevronLeft, ChevronRight, Plus } from 'lucide-react';
import { useCallback, useMemo, useState } from 'react';
import type { ComponentType } from 'react';
import { useDebounced } from '../../finances/invoicing/useDebounced';
import { LinkButton, useGestionNavigation } from '../../locataires/kit';
import { ORG_ROOT, useOrgPermission, useOrgTimezone } from '../../orgapi/hooks';
import { QueryState } from '../../orgapi/QueryState';
import { useOrgInfoSource } from '../../orgapi/source';
import { todayIn, zoneLabel } from '../../orgapi/zone';
import { AgendaList } from '../agenda/AgendaList';
import { AGENDA_VIEWS, isoWeekday, rangeDays, shiftAnchor, viewRange } from '../agenda/calendar';
import type { AgendaView, DateRange } from '../agenda/calendar';
import { DayCells } from '../agenda/DayCells';
import { AgendaFlows } from '../agenda/flows';
import type { FlowReport } from '../agenda/flows';
import { groupByDay } from '../agenda/items';
import type { AgendaSource } from '../agenda/labels';
import { agendaPaths } from '../agendaPaths';
import { PLANNING_ROOT, useOccurrences, useTasks } from '../hooks';
import { AgendaFilterBar } from './AgendaFilterBar';
import { DEFAULT_AGENDA_CRITERIA, defaultWeekdays, flowEntry, initialAgendaState, isAgendaFiltered, occurrenceEntry, periodSummary, taskEntry, toOccurrenceFilters } from './agendaView';
import type { AgendaCriteria, AgendaEntry } from './agendaView';
import { WeekGrid } from './WeekGrid';

const VIEW_LABELS: Readonly<Record<AgendaView, string>> = { jour: 'Jour', semaine: 'Semaine', mois: 'Mois', liste: 'Liste' };
const VIEW_ORDER: readonly AgendaView[] = ['jour', 'semaine', 'mois', 'liste'];
const TASK_PAGE_SIZE = 100;

export interface AgendaExtraFlowProps {
  range: DateRange;
  propertyId: string;
  unitId: string;
  q: string;
  report: (report: FlowReport) => void;
}

export interface AgencyAgendaPageProps {
  InspectionsFlow?: ComponentType<AgendaExtraFlowProps>;
}

export function AgencyAgendaPage({ InspectionsFlow }: AgencyAgendaPageProps) {
  const timezone = useOrgTimezone();
  const client = useQueryClient();
  if (timezone.data === undefined) {
    return <QueryState query={timezone} label="Chargement de l’agenda" title="Impossible de charger l’agenda" onRetry={() => { void client.invalidateQueries({ queryKey: ORG_ROOT }); }} />;
  }
  return <Agenda timeZone={timezone.data} InspectionsFlow={InspectionsFlow} />;
}

function Agenda({ timeZone, InspectionsFlow }: { timeZone: string } & AgencyAgendaPageProps) {
  const { Link, search } = useGestionNavigation();
  const { role } = useOrgInfoSource();
  const permission = useOrgPermission('planning');
  const client = useQueryClient();
  const today = todayIn(timeZone);
  const [state, setState] = useState(() => initialAgendaState(search, today));
  const [criteria, setCriteria] = useState(DEFAULT_AGENDA_CRITERIA);
  const [columns, setColumns] = useState<readonly string[] | null>(null);
  const [reports, setReports] = useState<Readonly<Partial<Record<AgendaSource | 'inspection', FlowReport>>>>({});
  const report = useCallback((source: AgendaSource, next: FlowReport) => { setReports((current) => ({ ...current, [source]: next })); }, []);
  const reportInspections = useCallback((next: FlowReport) => { setReports((current) => ({ ...current, inspection: next })); }, []);
  const q = useDebounced(criteria.q, 300);
  const range = viewRange(state.view, state.anchor);
  const days = rangeDays(range);
  const on = useMemo(() => new Set(criteria.sources), [criteria.sources]);
  const flowSources = useMemo(() => new Set<AgendaSource>(criteria.sources.filter((source) => source !== 'inspection')), [criteria.sources]);

  const occurrences = useOccurrences(range.from, range.to, on.has('event'), toOccurrenceFilters({ ...criteria, q }));
  const tasks = useTasks(
    {
      status: 'open',
      dueFrom: range.from,
      dueTo: range.to,
      perPage: TASK_PAGE_SIZE,
      ...(criteria.collaborator ? { assignee: criteria.collaborator } : {}),
      ...(criteria.propertyId ? { propertyId: criteria.propertyId } : {}),
      ...(criteria.unitId ? { unitId: criteria.unitId } : {}),
      ...(q.trim() ? { q: q.trim() } : {}),
    },
    on.has('task') && criteria.kind === '',
  );

  const entries = useMemo(() => {
    const collected: AgendaEntry[] = [];
    if (on.has('event')) collected.push(...(occurrences.data ?? []).map((occurrence) => occurrenceEntry(occurrence, timeZone)));
    if (on.has('task') && criteria.kind === '') collected.push(...(tasks.data?.items ?? []).map(taskEntry));
    for (const source of ['intervention', 'inspection', 'certificate'] as const) {
      if (on.has(source)) collected.push(...(reports[source]?.items ?? []).map(flowEntry));
    }
    return collected;
  }, [on, criteria.kind, occurrences.data, tasks.data, reports, timeZone]);

  const weekdays = columns ?? defaultWeekdays(days, entries);
  const shownDays = state.view === 'semaine' ? days.filter((day) => weekdays.includes(String(isoWeekday(day)))) : days;
  const change = (patch: Partial<AgendaCriteria>) => { setCriteria((current) => ({ ...current, ...patch })); };
  const openDay = (day: string) => { setState({ view: 'jour', anchor: day }); };
  const shift = (direction: 1 | -1) => { setState((current) => ({ ...current, anchor: shiftAnchor(current.view, current.anchor, direction) })); };
  const retry = () => { void client.invalidateQueries({ queryKey: PLANNING_ROOT }); };
  const eventsFailed = on.has('event') && occurrences.isError;
  const tasksFailed = on.has('task') && tasks.isError;
  const loading = (on.has('event') && occurrences.isPending && !occurrences.isError) || (on.has('task') && criteria.kind === '' && tasks.isPending && !tasks.isError);
  const inspections = on.has('inspection') ? reports.inspection : undefined;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Suivi' }, { label: 'Agenda' }]}
        title="Agenda"
        subtitle="Visites, états des lieux, interventions et relances, au même endroit."
        actions={
          <>
            <SegmentedControl label="Affichage" options={VIEW_ORDER.map((value) => ({ value, label: VIEW_LABELS[value] }))} value={state.view} onValueChange={(value) => { setState((current) => ({ ...current, view: AGENDA_VIEWS.find((candidate) => candidate === value) ?? 'semaine' })); }} />
            <Button variant="secondary" size="sm" aria-label="Période précédente" className="min-w-7 px-1.5" onClick={() => { shift(-1); }}>
              <Icon icon={ChevronLeft} />
            </Button>
            <Button variant="secondary" size="sm" onClick={() => { setState((current) => ({ ...current, anchor: today })); }}>Aujourd’hui</Button>
            <Button variant="secondary" size="sm" aria-label="Période suivante" className="min-w-7 px-1.5" onClick={() => { shift(1); }}>
              <Icon icon={ChevronRight} />
            </Button>
            {permission.write ? <LinkButton href={state.view === 'jour' ? agendaPaths.newEventOn(state.anchor) : agendaPaths.newEvent} variant="primary" icon={Plus}>Nouveau rendez-vous</LinkButton> : null}
          </>
        }
      />
      <ListCard aria-label="Agenda">
        <AgendaFilterBar
          criteria={criteria}
          onChange={change}
          summary={periodSummary(state.view, state.anchor, shownDays)}
          weekdays={state.view === 'semaine' ? weekdays : null}
          onWeekdaysChange={setColumns}
        />
        <p role="status" className="sr-only">{periodSummary(state.view, state.anchor, shownDays)}</p>
        <div className="flex flex-col gap-1 px-4 empty:hidden">
          <AgendaFlows range={range} enabled={flowSources} report={report} />
          {InspectionsFlow && on.has('inspection') ? <InspectionsFlow range={range} propertyId={criteria.propertyId} unitId={criteria.unitId} q={q.trim()} report={reportInspections} /> : null}
          {inspections?.status === 'error' ? <p role="alert" className="text-caption text-fg-danger">États des lieux : chargement impossible.</p> : null}
          {inspections?.status === 'forbidden' ? <p className="text-caption text-fg-subtle">États des lieux : masqués, votre rôle n’y donne pas accès.</p> : null}
          {inspections?.truncated ? <p className="text-caption text-fg-subtle">États des lieux : seuls les 100 premiers de la période sont affichés.</p> : null}
          {isAgendaFiltered(criteria) ? <p className="text-caption text-fg-subtle">Les filtres s’appliquent aux rendez-vous et, quand l’information existe, aux tâches et aux états des lieux. Les autres éléments restent tous affichés.</p> : null}
        </div>
        {eventsFailed ? <QueryState query={occurrences} label="Chargement des événements" title="Impossible de charger les événements" onRetry={retry} /> : null}
        {tasksFailed ? <QueryState query={tasks} label="Chargement des tâches" title="Impossible de charger les tâches" onRetry={retry} /> : null}
        {on.has('task') && tasks.data?.nextCursor != null ? <Alert tone="info" title="Période chargée en partie">Seules les 100 premières tâches de la période sont affichées : réduisez la période pour les voir toutes.</Alert> : null}
        {loading ? <p role="status" aria-busy="true" className="px-4 py-2 text-body text-fg-subtle">Chargement de la période…</p> : null}
        {state.view === 'semaine' ? <WeekGrid days={shownDays} entries={entries} today={today} /> : null}
        {state.view === 'liste' ? <div className="p-4"><AgendaList days={days} items={groupByDay(entries, days)} loading={loading || eventsFailed} /></div> : null}
        {state.view === 'mois' || state.view === 'jour' ? (
          <div className="p-4"><DayCells view={state.view} days={days} items={groupByDay(entries, days)} today={today} anchor={state.anchor} onOpenDay={openDay} /></div>
        ) : null}
      </ListCard>
      <p className="text-caption text-fg-subtle">
        Dates et heures affichées dans le fuseau de l’organisation : {zoneLabel(timeZone)}.{' '}
        {role === 'owner' || role === 'admin' ? <Link href={agendaPaths.timezone} className="text-action-on-subtle underline underline-offset-2">Modifier le fuseau horaire</Link> : null}
      </p>
    </>
  );
}
