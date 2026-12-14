import * as api from '../api/responses.fixtures';

const mandantA = { id: api.IDS.mandantA, display_name: 'Awa Diallo', type: 'individual', legal_form: null, email: 'awa@example.test', is_archived: false };
const mandantB = { id: api.IDS.mandantB, display_name: 'SCI Les Tilleuls', type: 'civil_company', legal_form: { key: 'sci', label: 'SCI' }, email: null, is_archived: false };

const lastSent = { published_at: '2026-10-05T09:00:00+02:00', period_start: '2026-09-01', period_end: '2026-09-30' };

export const reportsBoard = {
  data: {
    period: { from: '2026-10-01', to: '2026-10-31' },
    currency: 'EUR',
    rows: [
      {
        mandant: mandantA,
        mandates: [{ id: api.IDS.mandate, reference: 'MAN-2026-0001' }],
        unit_count: 2,
        status: 'to_generate',
        report: null,
        source: 'ledger',
        collected: api.eur(70000),
        fees: api.eur(5880),
        net: api.eur(64120),
        receipts_count: 1,
        last_sent: lastSent,
      },
      {
        mandant: mandantB,
        mandates: [{ id: api.IDS.mandate, reference: 'MAN-2026-0002' }],
        unit_count: 3,
        status: 'draft',
        report: { id: api.IDS.reportDraft, number: null, lock_version: 1, scheduled_for: null, published_at: null, first_read_at: null },
        source: 'ledger',
        collected: api.eur(100000),
        fees: api.eur(8400),
        net: api.eur(91600),
        receipts_count: 2,
        last_sent: null,
      },
    ],
    totals: { unit_count: 5, receipts_count: 3, collected: api.eur(170000), fees: api.eur(14280), net: api.eur(155720) },
    counts: { to_generate: 1, draft: 1, generated: 0, published: 0, sent_total: 4 },
    kpis: {
      last_send: { date: '2026-10-05', reports: 2, read: 1, period_start: '2026-09-01', period_end: '2026-09-30' },
      next_send: { date: '2026-11-05', source: 'payout_day' },
    },
  },
};
