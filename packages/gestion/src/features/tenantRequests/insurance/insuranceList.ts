import { formatDateFr } from '../../locataires/kit/dates';
import { fold } from '../../locataires/kit/useListView';
import { insuranceStatusBadge, rejectionReasonLabel } from './model';
import type { InsuranceSubmission } from './model';

export const SEGMENTS = [
  { id: 'a_traiter', label: 'À traiter' },
  { id: 'toutes', label: 'Toutes' },
] as const;
export type SegmentId = (typeof SEGMENTS)[number]['id'];

export const needsAction = (submission: Pick<InsuranceSubmission, 'status'>): boolean => submission.status !== 'accepted';

export const inSegment = (submission: Pick<InsuranceSubmission, 'status'>, segment: SegmentId): boolean => segment === 'toutes' || needsAction(submission);

export interface SubmissionRow {
  submission: InsuranceSubmission;
  tenant: string;
  unit: string;
  reference: string;
}

export function matchesRow({ submission, tenant, unit, reference }: SubmissionRow, query: string): boolean {
  const needle = fold(query.trim());
  if (needle === '') return true;
  return fold([tenant, unit, reference, submission.insurer, submission.policyNumber].join(' ')).includes(needle);
}

export const CSV_HEADERS = ['Locataire', 'Bien', 'Bail', 'Assureur', 'Police', 'Échéance', 'Déposée le', 'État'] as const;

export const csvRow = ({ submission, tenant, unit, reference }: SubmissionRow): string[] => [
  tenant,
  unit,
  reference,
  submission.insurer,
  submission.policyNumber,
  formatDateFr(submission.endsOn),
  formatDateFr(submission.createdAt),
  submission.rejectionReason === null ? insuranceStatusBadge[submission.status].label : `${insuranceStatusBadge[submission.status].label}, ${rejectionReasonLabel[submission.rejectionReason]}`,
];
