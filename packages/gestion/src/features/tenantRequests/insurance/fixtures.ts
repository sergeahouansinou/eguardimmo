import { IDS } from '../testing/fixtures';

export const SUBMISSION_IDS = {
  pending: '01934f6e-0000-7000-8000-000000000501',
  rejected: '01934f6e-0000-7000-8000-000000000502',
  accepted: '01934f6e-0000-7000-8000-000000000503',
  file: '01934f6e-0000-7000-8000-000000000511',
  certificate: '01934f6e-0000-7000-8000-000000000521',
} as const;

export const submissionPending = {
  id: SUBMISSION_IDS.pending,
  lease_id: IDS.lease,
  party_id: IDS.partyAwa,
  stored_file_id: SUBMISSION_IDS.file,
  insurer: 'MAIF',
  policy_number: 'POL-884201',
  starts_on: '2026-11-01',
  ends_on: '2027-10-31',
  status: 'pending',
  rejection_reason: null,
  note: null,
  decided_by_user_id: null,
  decided_at: null,
  certificate_id: null,
  created_at: '2026-11-16T09:30:00+00:00',
};

export const submissionRejected = {
  ...submissionPending,
  id: SUBMISSION_IDS.rejected,
  party_id: IDS.partyMarc,
  status: 'rejected',
  rejection_reason: 'unreadable',
  note: 'La page 2 est coupée.',
  decided_by_user_id: IDS.user,
  decided_at: '2026-11-17T10:00:00+00:00',
};

export const submissionAccepted = {
  ...submissionPending,
  id: SUBMISSION_IDS.accepted,
  status: 'accepted',
  decided_by_user_id: IDS.user,
  decided_at: '2026-11-17T10:00:00+00:00',
  certificate_id: SUBMISSION_IDS.certificate,
};

export const overview = {
  coverage: { state: 'expiring', ends_on: '2026-12-15' },
  submissions: [submissionPending, submissionRejected],
};

export const registerMissing = {
  lease: { id: IDS.lease, reference: 'BL-2026-0042' },
  tenants: [{ id: IDS.partyAwa, display_name: 'Awa Diallo' }],
  unit: {
    id: IDS.unit,
    reference: 'A12',
    property: { id: IDS.property, name: 'Résidence des Lilas' },
    address: { line1: '5 rue Vendôme', line2: null, postal_code: '69006', city: 'Lyon', country: 'FR' },
  },
  insurer: 'MAIF',
  ends_on: null,
  state: 'missing',
  rejected: false,
  pending_submission_id: SUBMISSION_IDS.pending,
  last_reminded_at: null,
  remind_available_on: null,
};

export const registerReminded = {
  ...registerMissing,
  lease: { id: IDS.leaseB, reference: 'BL-2026-0043' },
  tenants: [{ id: IDS.partyMarc, display_name: 'Marc Chevalier' }],
  insurer: null,
  rejected: true,
  pending_submission_id: null,
  last_reminded_at: '2026-12-10T09:00:00+00:00',
  remind_available_on: '2026-12-17',
};

export function registerPage(data: readonly unknown[] = [registerMissing, registerReminded], meta: Record<string, unknown> = {}) {
  return {
    data,
    meta: { page: 1, per_page: 25, total: data.length, last_page: 1, as_of: '2026-12-14', ...meta },
    counts: { to_process: 3, all: 14 },
    kpis: {
      total: 14,
      conforming: 12,
      missing: { count: 2, names: ['Awa Diallo', 'Marc Chevalier'], lease_ids: [IDS.lease, IDS.leaseB] },
      expiring: { count: 1, names: ['Léa Vidal'], days: 30 },
      reminders_this_month: 3,
      pending_submissions: 1,
    },
    facets: { properties: [{ id: IDS.property, label: 'Résidence des Lilas' }] },
  };
}
