import { DEBT_IDS, eur } from '../../../finances/recovery/api/debts.fixtures';

export const TENANT_IDS = {
  org: '01a26941-0000-7000-8000-0000000000aa',
  louis: DEBT_IDS.louis,
  anais: DEBT_IDS.anais,
  lease: DEBT_IDS.louisLease,
  unit: DEBT_IDS.unit,
  property: DEBT_IDS.property,
  mandant: DEBT_IDS.mandant,
  document: '01a26941-0008-7000-8000-000000000001',
  file: '01a26941-0008-7000-8000-000000000002',
  thread: '01a26941-0009-7000-8000-000000000001',
  paidInstallment: '01a26941-0006-7000-8000-000000000002',
  openInstallment: DEBT_IDS.installment,
};

const lease = {
  id: TENANT_IDS.lease,
  reference: 'BL-2026-00012',
  phase: 'running',
  state: 'late',
  letting: 'unfurnished',
  regime_key: 'fr.residential.unfurnished',
  start_date: '2026-04-01',
  end_date: '2027-03-31',
  departure_on: null,
  currency: 'EUR',
  is_archived: false,
};

const unit = {
  id: TENANT_IDS.unit,
  reference: 'Studio 4',
  property: { id: TENANT_IDS.property, name: 'Résidence Vendôme' },
  address: { line1: '5 rue Vendôme', postal_code: '69006', city: 'Lyon', country: 'FR' },
  unit_type: { key: 'studio', semantic_key: 'residential' },
  surface_hundredths: 2400,
  floor: 2,
};

const rent = { rent: eur(40000), charges: eur(5000), vat: eur(0), total: eur(45000), deposit: eur(40000) };

export const louisRow = {
  id: TENANT_IDS.louis,
  display_name: 'Louis Petit',
  kind: 'person',
  email: 'louis.petit@exemple.fr',
  phone: '+33612345678',
  is_archived: false,
  since: '2026-04-01',
  state: 'unpaid',
  lease,
  leases_count: 1,
  unit,
  mandant: { id: TENANT_IDS.mandant, display_name: 'Famille Bernard' },
  rent,
  debt: { amount: eur(45000), oldest_due_date: '2026-11-01', days_late: 12, installments: 1 },
  follow_ups: [],
  last_payment: { received_on: '2026-10-03', amount: eur(45000) },
  insurance: { state: 'covered', until: '2027-03-31' },
};

export const anaisRow = {
  ...louisRow,
  id: TENANT_IDS.anais,
  display_name: 'Anaïs Roux',
  email: null,
  phone: null,
  state: 'up_to_date',
  lease: { ...lease, id: DEBT_IDS.anaisLease, reference: 'BL-2026-00013', state: 'up_to_date' },
  debt: null,
  last_payment: null,
  insurance: { state: 'missing', until: null },
};

export function tenantsPage(rows: readonly unknown[] = [louisRow, anaisRow], meta: Partial<Record<'page' | 'per_page' | 'total' | 'last_page', number>> = {}) {
  return {
    data: rows,
    meta: { page: 1, per_page: 25, total: rows.length, last_page: 1, as_of: '2026-11-13', ...meta },
    counts: { all: 2, debt: 1, notice: 0, without_insurance: 1, former: 3, without_lease: 4, to_follow: 1 },
    kpis: {
      tenants: { total: 2, leases: 2, notice: 0 },
      debt: { amount: eur(45000), tenants: 1, oldest_days: 12 },
      punctuality: { since: '2026-08-13', on_time: 11, total: 12, percent: 91 },
      without_insurance: 1,
    },
    facets: {
      mandants: [{ id: TENANT_IDS.mandant, label: 'Famille Bernard' }],
      properties: [{ id: TENANT_IDS.property, label: 'Résidence Vendôme' }],
      debt: {
        situation: { in_debt: 1, over_one_rent: 0, over_three_rents: 0 },
        age: { '0_30': 1, '31_60': 0, '61_90': 0, over_90: 0 },
        follow_up: { payment_plan: 0, procedure: 0 },
      },
    },
  };
}

export const louisDetail = {
  data: {
    ...louisRow,
    address: { line1: '5 rue Vendôme', line2: null, postal_code: '69006', city: 'Lyon', country: 'FR' },
    portal_active: true,
    iban_last4: '5530',
    punctuality: { on_time: 7, total: 8, percent: 87 },
    installments: { total: 8, paid: 7, unpaid: 1, settled_on: { [TENANT_IDS.paidInstallment]: '2026-10-03' } },
    leases: [{ ...lease, unit, rent, guarantors: [{ id: DEBT_IDS.anais, display_name: 'Anaïs Roux' }] }],
    counts: { leases: 1, documents: 1, messages: 1 },
  },
};

const installment = {
  id: TENANT_IDS.openInstallment,
  lease: { id: TENANT_IDS.lease, reference: 'BL-2026-00012' },
  party_id: TENANT_IDS.louis,
  unit_id: TENANT_IDS.unit,
  period: { start: '2026-11-01', end: '2026-11-30' },
  due_date: '2026-11-01',
  status: 'issued',
  is_overdue: true,
  amounts: { rent: eur(40000), charges: eur(5000), vat: eur(0), total: eur(45000) },
  outstanding: eur(45000),
  issued_on: '2026-10-25',
  cancelled_on: null,
  cancellation_reason: null,
  notice: null,
  receipt: null,
  receipt_state: 'not_due',
};

export const installmentsPage = {
  data: [
    installment,
    { ...installment, id: TENANT_IDS.paidInstallment, period: { start: '2026-10-01', end: '2026-10-31' }, due_date: '2026-10-01', status: 'paid', is_overdue: false, outstanding: null },
  ],
  links: { first: null, last: null, prev: null, next: null },
  meta: { path: 'https://api.test/rent/installments', per_page: 100, next_cursor: null, prev_cursor: null },
};

export const documentsPage = (subject: 'party' | 'lease') => ({
  data:
    subject === 'party'
      ? [
          {
            id: TENANT_IDS.document,
            kind: 'other',
            archived_at: null,
            filed_by_user_id: null,
            lock_version: 1,
            created_at: '2026-04-02T09:00:00+00:00',
            file: {
              id: TENANT_IDS.file,
              name: 'piece-identite.pdf',
              mime_type: 'application/pdf',
              size_bytes: 1024,
              scan_status: 'clean',
              subject: { type: 'party', id: TENANT_IDS.louis },
              retention_until: null,
            },
          },
        ]
      : [],
  meta: { per_page: 25, next_cursor: null },
});

const thread = {
  id: TENANT_IDS.thread,
  kind: 'tenant',
  subject: 'Je règle le 15/11',
  status: 'open',
  closed_at: null,
  party: { id: TENANT_IDS.louis, name: 'Louis Petit' },
  lease: { id: TENANT_IDS.lease, reference: 'BL-2026-00012' },
  mandate: null,
  assignee: null,
  preview: 'Bonjour, je règle le loyer le 15.',
  last_message_at: '2026-11-12T10:00:00+00:00',
  last_author_side: 'counterpart',
  last_author_name: 'Louis Petit',
  unread: true,
  archived: false,
  awaiting_reply: true,
  message_count: 2,
  has_attachments: false,
  counterpart_last_read_at: null,
  muted_until: null,
  muted_reason: null,
};

export const threadsPage = {
  data: [thread, { ...thread, id: '01a26941-0009-7000-8000-000000000002', subject: 'Fil d’un autre locataire', party: { id: TENANT_IDS.anais, name: 'Anaïs Roux' } }],
  meta: { has_more: false, next_cursor: null, counts: {} },
};
