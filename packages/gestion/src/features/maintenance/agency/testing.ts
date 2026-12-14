import * as api from '../api/responses.fixtures';

const row = api.interventionsPage.data[0];
const unit = row?.unit;

export const agencyRow = {
  ...row,
  title: 'Fuite sous l’évier',
  priority: 'urgent',
  due_on: '2026-11-16',
  status: 'quoting',
  property: unit ? { id: row.property_id, name: unit.property_name } : null,
  mandant: { id: api.IDS.mandant, name: 'Marc Chevalier' },
  supplier: { id: api.IDS.supplierParty, name: 'Plomberie Sanvi' },
  pending_quote: { id: api.IDS.quote, supplier_party_id: api.IDS.supplierParty, supplier_name: 'Plomberie Sanvi', issued_on: '2026-11-13', total_gross: { amount: 38000, currency: 'EUR' } },
};

export const agencyPage = (rows: readonly unknown[], total = rows.length) => ({
  data: rows,
  meta: {
    per_page: 25,
    page: 1,
    total,
    last_page: 1,
    current_page: 1,
    tabs: { open: 3, done: 8, archived: 0 },
    kpis: {
      open: { count: 3, urgent: 1 },
      quotes_to_submit: { count: 1, first: { intervention_id: api.IDS.intervention, title: 'Plomberie', unit: unit ?? null, amount: { amount: 38000, currency: 'EUR' } } },
      completed_last_month: { month: '2026-10', count: 5, average_days: 4 },
    },
  },
});

const base = api.advancedDetail.data;

export const agencyDetail = {
  data: {
    ...base,
    status: 'quoting',
    priority: 'urgent',
    due_on: '2026-11-16',
    property: { id: base.property_id, name: base.unit.property_name },
    pending_quote: null,
    address: { line1: '12 rue des Cheminots', line2: null, postal_code: '75012', city: 'Paris', country: 'FR' },
    mandate: { id: base.mandate_id, reference: 'MDT-2025-003' },
    tenants: [{ id: api.IDS.reporter, name: 'Anaïs Roux', lease_id: base.lease_id }],
    supplier_contact: { name: 'Plomberie Sanvi', phone: '01 45 00 00 00', email: null },
    files: base.files.map((file) => ({ ...file, name: 'evier-fuite.jpg', mime_type: 'image/jpeg', size_bytes: 1024 })),
    visits: [{ id: api.IDS.visit, intervention_id: base.id, supplier_party_id: base.supplier.id, scheduled_on: '2026-11-16', slot: 'morning', presence_required: true, status: 'proposed', requested_on: null, requested_slot: null, contact_name: 'Koffi Sanvi', contact_phone: null, lock_version: 1 }],
    quotes: base.quotes.map((quote) => ({ ...quote, status: 'received', issued_on: '2026-11-13', total_gross: { amount: 38000, currency: 'EUR' }, supplier_name: 'Plomberie Sanvi' })),
    approvals: [],
    ceiling_amount: { amount: 30000, currency: 'EUR' },
    estimated_amount: { amount: 38000, currency: 'EUR' },
  },
};

export const contextBody = {
  data: {
    unit: unit ?? null,
    property: { id: row?.property_id, name: unit?.property_name },
    mandate: { id: base.mandate_id, reference: 'MDT-2025-003', is_suspended: false },
    mandant: { id: api.IDS.mandant, name: 'Marc Chevalier' },
    works_limit: { amount: 30000, currency: 'EUR' },
    lease: { id: base.lease_id, reference: 'BAIL-2026-001' },
    tenants: [{ id: api.IDS.reporter, name: 'Anaïs Roux', lease_id: base.lease_id }],
  },
};
