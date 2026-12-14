import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { saveBlob } from '../../finances/rent/download';
import { maintenanceUrl, renderMaintenance } from '../testing';
import { QuotesRoute } from './QuotesRoute';

vi.mock('../../finances/rent/download', () => ({ saveBlob: vi.fn(), safeFilename: (name: string) => name }));

const SLOW = { timeout: 4000 };
const id = (suffix: string) => `01a27415-a612-716a-a398-${suffix.padStart(12, '0')}`;
const eur = (amount: number) => ({ amount, currency: 'EUR' });
const QUOTE = id('1');
const INTERVENTION = id('2');
const FILE = id('3');

const submission = (status = 'received', overrides: Record<string, unknown> = {}) => ({
  data: {
    quote: {
      id: QUOTE, reference: 'DEV-f989a2', status, kind: 'initial', issued_on: '2026-11-13', valid_until: '2026-12-31', message: 'Fuite active.', lock_version: 1, file_id: FILE,
      lines: [{ position: 1, label: 'Réparation du siphon', quantity_milli: 2000, unit: 'h', unit_price: eur(30000), net_amount: eur(30000), tax_rate_pcm: 20000, gross_amount: eur(36000) }],
      total_net: eur(30000), total_tax: eur(6000), total_gross: eur(36000),
    },
    supplier: { id: id('4'), name: 'Plomberie Sanvi', kind: 'company' },
    intervention: { id: INTERVENTION, reference: 'INT-2026-0001', title: 'Fuite sous l’évier', priority: 'urgent', status: 'quoting', responsibility: 'owner', unit: { id: id('5'), reference: 'Studio 4', property_name: 'Résidence Delannoy' } },
    mandate: { id: id('6'), reference: 'M-2026-55771' },
    mandant: { id: id('7'), name: 'Marc Chevalier', kind: 'person' },
    ceiling: { amount: eur(20000), committed_with_quote: eur(36000), exceeded_by: eur(16000), requires_approval: true },
    approval: null,
    response_deadline_hours: 48,
    next_payout_on: '2026-12-05',
    ...overrides,
  },
});

const route = `GET ${maintenanceUrl(`/quotes/${QUOTE}/submission`)}`;
const submit = `POST ${maintenanceUrl(`/interventions/${INTERVENTION}/quotes/${QUOTE}/submit`)}`;
const search = `devis=${QUOTE}`;
const text = () => document.body.textContent.replace(/\s/g, ' ');
const heading = () => screen.findByRole('heading', { level: 1, name: /Devis DEV-f989a2, Studio 4/ }, SLOW);

beforeEach(() => { vi.mocked(saveBlob).mockClear(); });

describe('soumission d’un devis au mandant', () => {
  it('rend le détail, le dépassement du plafond et le destinataire', async () => {
    renderMaintenance(<QuotesRoute />, { [route]: { body: submission() } }, { search });
    await heading();

    expect(screen.getByText('À soumettre')).toBeTruthy();
    expect(text()).toContain('Devis de Plomberie Sanvi du 13/11/2026, à faire valider par Marc Chevalier avant toute intervention.');
    expect(text()).toContain('360 € dépassent de 160 € le plafond du mandat');
    expect(text()).toContain('Le mandat M-2026-55771 fixe à 200 €');
    expect(text()).toContain('TVA 20 %');
    expect(text()).toContain('Charges du propriétaire');
    expect(text()).toContain('Reversement du 05/12/2026');
    expect(within(screen.getByRole('region', { name: 'Message joint' })).getByText('Fuite active.')).toBeTruthy();
    expect(within(screen.getByRole('table', { name: 'Lignes du devis' })).getByText('2 h')).toBeTruthy();
  });

  it('soumet après confirmation seulement', async () => {
    const { callsTo } = renderMaintenance(<QuotesRoute />, { [route]: { body: submission() }, [submit]: { body: { data: {} } } }, { search });
    await heading();

    await userEvent.click(screen.getByRole('button', { name: 'Soumettre au mandant' }));
    const dialog = await screen.findByRole('alertdialog').catch(() => screen.findByRole('dialog'));
    expect(callsTo('POST', maintenanceUrl(`/interventions/${INTERVENTION}/quotes/${QUOTE}/submit`))).toHaveLength(0);
    await userEvent.click(within(dialog).getByRole('button', { name: 'Soumettre le devis' }));

    await waitFor(() => { expect(callsTo('POST', maintenanceUrl(`/interventions/${INTERVENTION}/quotes/${QUOTE}/submit`))).toHaveLength(1); }, SLOW);
  });

  it('télécharge la pièce du devis', async () => {
    const { callsTo } = renderMaintenance(<QuotesRoute />, {
      [route]: { body: submission() },
      [`GET ${maintenanceUrl(`/interventions/${INTERVENTION}/files/${FILE}`)}`]: { pdf: '%PDF-1.7' },
    }, { search });
    await heading();

    await userEvent.click(screen.getByRole('button', { name: 'Télécharger le PDF' }));

    await waitFor(() => { expect(vi.mocked(saveBlob)).toHaveBeenCalledTimes(1); }, SLOW);
    expect(vi.mocked(saveBlob).mock.calls[0]?.[1]).toBe('devis-DEV-f989a2.pdf');
    expect(callsTo('GET', maintenanceUrl(`/interventions/${INTERVENTION}/files/${FILE}`))).toHaveLength(1);
  });

  it('ne propose plus la soumission d’un devis déjà soumis', async () => {
    const approval = { id: id('8'), status: 'pending', requested_at: '2026-11-13T09:00:00+00:00', decide_before: '2026-11-15T09:00:00+00:00' };
    renderMaintenance(<QuotesRoute />, { [route]: { body: submission('submitted', { approval }) } }, { search });
    await heading();

    expect(text()).toContain('réponse attendue avant le 15/11/2026');
    expect(screen.queryByRole('button', { name: 'Soumettre au mandant' })).toBeNull();
  });

  it('ne propose pas la soumission à un rôle en lecture', async () => {
    renderMaintenance(<QuotesRoute />, { [route]: { body: submission() } }, { search, role: 'accountant' });
    await heading();

    expect(screen.queryByRole('button', { name: 'Soumettre au mandant' })).toBeNull();
  });

  it('dit qu’un devis inconnu est indisponible', async () => {
    renderMaintenance(<QuotesRoute />, { [route]: { status: 404, body: { type: 'about:blank', title: 'x', status: 404, code: 'intervention_quote_not_found', detail: 'Devis introuvable.' } } }, { search });

    expect(await screen.findByText('Devis indisponible', {}, SLOW)).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Voir tous les devis' }).getAttribute('href')).toBe('/devis');
  });

  it('garde la liste des devis sans paramètre', async () => {
    const { calls } = renderMaintenance(<QuotesRoute />, { [`GET ${maintenanceUrl('/quotes')}`]: { body: { data: [], meta: { per_page: 25, next_cursor: null } } } });

    expect(await screen.findByRole('heading', { level: 1, name: 'Devis' }, SLOW)).toBeTruthy();
    expect(calls.some((call) => call.path.endsWith('/submission'))).toBe(false);
  });
});
