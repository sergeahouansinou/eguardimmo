import { formatDateFr } from '../../locataires/kit/dates';
import { fold } from '../../locataires/kit/useListView';
import { kindShort, performerLabel, publicationBadge } from './model';
import type { Inspection } from './model';

export const SEGMENTS = [
  { id: 'tous', label: 'Tous' },
  { id: 'brouillons', label: 'Brouillons' },
  { id: 'publies', label: 'Publiés' },
] as const;
export type SegmentId = (typeof SEGMENTS)[number]['id'];

export function inSegment(inspection: Inspection, segment: SegmentId): boolean {
  if (segment === 'tous') return true;
  return (inspection.publishedAt !== null) === (segment === 'publies');
}

export function matchesInspection(inspection: Inspection, query: string): boolean {
  const needle = fold(query.trim());
  if (needle === '') return true;
  const text = [kindShort[inspection.kind], formatDateFr(inspection.performedOn), performerLabel[inspection.performedBy], publicationBadge(inspection).label, ...inspection.signatories.map((signatory) => signatory.name)].join(' ');
  return fold(text).includes(needle);
}

export const CSV_HEADERS = ['Type', 'Date', 'Réalisé par', 'Signataires', 'État'] as const;

export const csvRow = (inspection: Inspection): string[] => [
  kindShort[inspection.kind],
  formatDateFr(inspection.performedOn),
  performerLabel[inspection.performedBy],
  inspection.signatories.map((signatory) => signatory.name).join(', '),
  publicationBadge(inspection).label,
];
