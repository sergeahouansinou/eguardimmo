'use client';

import { Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow, cx } from '@eguardimmo/ui';
import { useGestionNavigation } from '../../locataires/kit';
import { fullDayLabel } from '../agenda/calendar';
import { entriesAt, hourRows } from './agendaView';
import type { AgendaEntry, EntryTone } from './agendaView';

const TONES: Readonly<Record<EntryTone, string>> = {
  action: 'bg-action-subtle text-action-on-subtle',
  success: 'bg-success text-success-fg',
  warning: 'bg-warning text-warning-fg',
  danger: 'bg-danger text-danger-fg',
};

const format = (iso: string, options: Intl.DateTimeFormatOptions): string => new Intl.DateTimeFormat('fr-FR', { ...options, timeZone: 'UTC' }).format(new Date(`${iso}T12:00:00Z`));
const capitalized = (text: string): string => text.charAt(0).toUpperCase() + text.slice(1);

function EventCard({ entry }: { entry: AgendaEntry }) {
  const { Link } = useGestionNavigation();
  return (
    <Link href={entry.href} className={cx('flex w-full min-w-0 flex-col rounded-md px-2 py-1.5 text-caption whitespace-normal [overflow-wrap:anywhere] hover:underline focus-visible:outline-2 focus-visible:outline-focus', TONES[entry.tone])}>
      <span className="font-semibold">{entry.title}</span>
      <span>{entry.detail ?? entry.label}</span>
      <span className="sr-only">{`, ${entry.label}${entry.time ? `, ${entry.time}` : ''}`}</span>
    </Link>
  );
}

export function WeekGrid({ days, entries, today }: { days: readonly string[]; entries: readonly AgendaEntry[]; today: string }) {
  const visible = entries.filter((entry) => days.includes(entry.date));
  const rows: (number | null)[] = [...(visible.some((entry) => entry.time === null) ? [null] : []), ...hourRows(visible)];
  return (
    <Table density="list" scrollLabel="Semaine" className="min-w-[640px] table-fixed">
      <TableHead>
        <TableRow>
          <TableHeaderCell className="w-16">
            <span className="sr-only">Heure</span>
          </TableHeaderCell>
          {days.map((day) => (
            <TableHeaderCell key={day} aria-current={day === today ? 'date' : undefined} className={cx('border-l border-line py-1.5', day === today && 'bg-action-subtle text-action-on-subtle')}>
              <span aria-hidden="true" className="flex flex-col">
                <span>{capitalized(format(day, { weekday: 'short', day: 'numeric' }))}</span>
                <span className="font-normal">{format(day, { month: 'long', year: 'numeric' })}</span>
              </span>
              <span className="sr-only">{fullDayLabel(day)}</span>
            </TableHeaderCell>
          ))}
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((hour) => (
          <TableRow key={hour ?? 'day'} className="hover:bg-transparent">
            <th scope="row" className="border-r border-line px-2 py-1.5 text-left align-top text-caption font-normal text-fg-subtle">
              {hour === null ? 'Journée' : `${String(hour).padStart(2, '0')}:00`}
            </th>
            {days.map((day) => (
              <TableCell key={day} className="border-l border-line px-1 py-1 align-top whitespace-normal">
                <span className="flex flex-col gap-1">
                  {entriesAt(visible, day, hour).map((entry) => (
                    <EventCard key={entry.key} entry={entry} />
                  ))}
                </span>
              </TableCell>
            ))}
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
