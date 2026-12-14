import { isAgendaView, isIsoDate, isoWeekday, periodLabel } from '../agenda/calendar';
import type { AgendaView } from '../agenda/calendar';
import { compareItems, occurrenceItem, taskItem } from '../agenda/items';
import type { AgendaItem } from '../agenda/items';
import { SOURCE_LABELS } from '../agenda/labels';
import type { EventKind, EventSearchField, Occurrence, OccurrenceFilters, PlanningTask } from '../model';

export const AGENCY_SOURCES = ['event', 'task', 'intervention', 'inspection', 'certificate'] as const;
export type AgencySource = (typeof AGENCY_SOURCES)[number];

export const AGENCY_SOURCE_LABELS: Readonly<Record<AgencySource, string>> = { ...SOURCE_LABELS, inspection: 'États des lieux' };

export type EntryTone = 'action' | 'success' | 'warning' | 'danger';

export interface AgendaEntry extends AgendaItem {
  tone: EntryTone;
}

export interface AgendaCriteria {
  q: string;
  searchIn: EventSearchField;
  kind: EventKind | '';
  collaborator: string;
  propertyId: string;
  unitId: string;
  sources: readonly AgencySource[];
}

export const DEFAULT_AGENDA_CRITERIA: AgendaCriteria = { q: '', searchIn: 'all', kind: '', collaborator: '', propertyId: '', unitId: '', sources: AGENCY_SOURCES };

export function initialAgendaState(search: URLSearchParams, today: string): { view: AgendaView; anchor: string } {
  const view = search.get('vue');
  const date = search.get('date');
  return { view: isAgendaView(view) ? view : 'semaine', anchor: isIsoDate(date) ? date : today };
}

export const isAgendaFiltered = (criteria: AgendaCriteria): boolean => [criteria.q.trim(), criteria.kind, criteria.collaborator, criteria.propertyId, criteria.unitId].some((value) => value !== '');

export function toOccurrenceFilters(criteria: AgendaCriteria): OccurrenceFilters | undefined {
  if (!isAgendaFiltered(criteria)) return undefined;
  const q = criteria.q.trim();
  return {
    kind: criteria.kind || null,
    collaborator: criteria.collaborator || null,
    propertyId: criteria.propertyId || null,
    unitId: criteria.unitId || null,
    q: q || null,
    searchIn: q ? criteria.searchIn : null,
  };
}

const EVENT_TONES: Readonly<Record<EventKind, EntryTone>> = { visit: 'action', appointment: 'success', deadline: 'warning', reminder: 'warning' };

const joined = (parts: readonly (string | null | undefined)[]): string | undefined => parts.filter(Boolean).join(', ') || undefined;

export function occurrenceEntry(occurrence: Occurrence, timeZone: string): AgendaEntry {
  const people = [...(occurrence.attendeeNames ?? []), ...(occurrence.tenants ?? []).map((tenant) => tenant.name)];
  return {
    ...occurrenceItem(occurrence, timeZone),
    tone: EVENT_TONES[occurrence.kind],
    detail: joined([occurrence.unit?.reference ?? occurrence.property?.name, ...new Set(people)]),
  };
}

export function taskEntry(task: PlanningTask): AgendaEntry {
  return {
    ...taskItem(task),
    tone: task.isOverdue ? 'danger' : 'warning',
    detail: joined([task.unit?.reference ?? task.property?.name, ...(task.tenants ?? []).map((tenant) => tenant.name)]),
  };
}

export function flowEntry(item: AgendaItem): AgendaEntry {
  const tone: EntryTone = item.alert || item.source === 'inspection' ? 'danger' : item.source === 'certificate' ? 'warning' : 'action';
  return { ...item, tone };
}

export const DEFAULT_HOURS: readonly number[] = [9, 10, 11, 14, 15, 16];

export function hourRows(entries: readonly AgendaEntry[]): number[] {
  const used = entries.flatMap((entry) => (entry.time === null ? [] : [Number(entry.time.slice(0, 2))]));
  return [...new Set([...DEFAULT_HOURS, ...used])].sort((a, b) => a - b);
}

export function entriesAt(entries: readonly AgendaEntry[], day: string, hour: number | null): AgendaEntry[] {
  return entries
    .filter((entry) => entry.date === day && (entry.time === null ? hour === null : Number(entry.time.slice(0, 2)) === hour))
    .sort(compareItems);
}

export function defaultWeekdays(days: readonly string[], entries: readonly AgendaEntry[]): string[] {
  return days.filter((day) => isoWeekday(day) <= 5 || entries.some((entry) => entry.date === day)).map((day) => String(isoWeekday(day)));
}

export function periodSummary(view: AgendaView, anchor: string, days: readonly string[]): string {
  if (view !== 'semaine') return periodLabel(view, anchor);
  const first = days[0];
  if (first === undefined) return periodLabel(view, anchor);
  const last = days.at(-1) ?? first;
  const day = (iso: string, withMonth: boolean) => new Intl.DateTimeFormat('fr-FR', { day: 'numeric', ...(withMonth ? { month: 'long' } : {}), timeZone: 'UTC' }).format(new Date(`${iso}T12:00:00Z`));
  return `Semaine du ${day(first, first.slice(0, 7) !== last.slice(0, 7))} au ${day(last, true)}`;
}
