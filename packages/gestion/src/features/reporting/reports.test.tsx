import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { norm } from '../../../test/lots';
import { downloadCsv } from '../locataires/kit/csv';
import * as api from './api/responses.fixtures';
import { ReportsPage } from './ReportsPage';
import { renderReporting, reportingUrl } from './testing';

vi.mock('../locataires/kit/csv', async (importOriginal) => ({ ...(await importOriginal<typeof import('../locataires/kit/csv')>()), downloadCsv: vi.fn() }));

const SLOW = { timeout: 4000 };
const LIST = `GET ${reportingUrl('/management-reports')}`;

async function waitForTable() {
  const table = await screen.findByRole('table', { name: 'Comptes rendus de gestion' }, SLOW);
  await waitFor(() => { expect(within(table).getByText('SCI Les Tilleuls')).toBeTruthy(); }, SLOW);
  return table;
}

describe('liste des comptes rendus', () => {
  it('affiche chaque état avec les montants du serveur et les tirets d’un brouillon', async () => {
    const { container } = renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsPage } });
    const table = await waitForTable();
    const rows = within(table).getAllByRole('row').slice(1).map((row) => norm(row.textContent));
    expect(rows[0]).toContain('Brouillon');
    expect(rows[0]).toContain('Brouillon————Reprendre');
    expect(rows[1]).toContain('Awa Diallo');
    expect(rows[1]).toContain('700 €');
    expect(rows[1]).toContain('58,80 €');
    expect(rows[1]).toContain('641,20 €');
    expect(rows[2]).toContain('CR-2026-0001');
    expect(rows[2]).toContain('Publié le');
    await expectNoA11yViolations(container);
  });

  it('annonce les comptes rendus à générer avec un lien vers la génération pré-remplie', async () => {
    renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsPage } });
    expect(await screen.findByText(/1 compte rendu à générer pour/, undefined, SLOW)).toBeTruthy();
    const link = screen.getByRole('link', { name: 'Générer maintenant' });
    const href = link.getAttribute('href') ?? '';
    expect(href).toContain('/comptes-rendus/nouveau?');
    expect(href).toContain('du=2026-10-01');
    expect(href).toContain(`mandants=${api.IDS.mandantA}`);
  });

  it('une liste vide propose la génération', async () => {
    renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsEmpty } });
    expect(await screen.findByText('Aucun compte rendu', undefined, SLOW)).toBeTruthy();
    expect(screen.queryByText(/à générer pour/)).toBeNull();
  });

  it('filtre par état côté serveur et pagine par curseur', async () => {
    const { callsTo } = renderReporting(<ReportsPage />, {
      [LIST]: (call) => ({ body: call.search.get('cursor') === 'curseur-2' ? api.reportsPageNext : api.reportsPageFirst }),
    });
    const user = userEvent.setup();
    await screen.findByRole('table', { name: 'Comptes rendus de gestion' }, SLOW);
    await user.click(screen.getByRole('button', { name: /Suivant/ }));
    await waitFor(() => { expect(callsTo('GET', reportingUrl('/management-reports')).some((call) => call.search.get('cursor') === 'curseur-2')).toBe(true); }, SLOW);
    await waitFor(() => { expect(screen.getByText('CR-2026-0001')).toBeTruthy(); }, SLOW);
  });

  it('une panne est signalée', async () => {
    renderReporting(<ReportsPage />, { [LIST]: { status: 500, body: api.problem('server_error', 'x') } });
    expect(await screen.findByRole('alert', undefined, SLOW)).toBeTruthy();
  });

  it('une organisation de type particulier voit l’indisponibilité et ne lit rien', async () => {
    const { callsTo } = renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsPage } }, { kind: 'individual' });
    expect(await screen.findByText('Comptes rendus indisponibles pour ce compte', undefined, SLOW)).toBeTruthy();
    expect(callsTo('GET', reportingUrl('/management-reports'))).toHaveLength(0);
  });
});

describe('colonnes et export de la liste', () => {
  beforeEach(() => {
    vi.mocked(downloadCsv).mockClear();
  });

  it('nomme les colonnes comme la planche et calcule le net à reverser sans le confondre avec le reversement exécuté', async () => {
    renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsPageUnpaid } });
    const table = await screen.findByRole('table', { name: 'Comptes rendus de gestion' }, SLOW);
    const headers = within(table).getAllByRole('columnheader').map((cell) => cell.textContent);
    expect(headers).toContain('Net à reverser');
    expect(headers).toContain('Dernier envoi');
    expect(headers).not.toContain('Reversé');
    expect(headers).not.toContain('Publication');
    const row = norm(within(table).getAllByRole('row')[1]?.textContent);
    expect(row).toContain('636,20 €');
  });

  it('exporte en CSV les lignes chargées avec le net à reverser', async () => {
    renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsPage } });
    await waitForTable();
    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));
    expect(downloadCsv).toHaveBeenCalledTimes(1);
    const [filename, content] = vi.mocked(downloadCsv).mock.calls[0] ?? [];
    expect(filename).toBe('comptes-rendus.csv');
    const lines = String(content).split('\r\n');
    expect(lines[0]).toBe('Mandant;Période;État;Loyers encaissés;Honoraires;Net à reverser;Dernier envoi');
    expect(lines).toHaveLength(4);
    expect(lines[1]).toBe('SCI Les Tilleuls;Octobre 2026;Brouillon;;;;—');
    expect(lines[2]).toContain('Awa Diallo;Octobre 2026;Généré;700;58,80;641,20;');
    expect(lines[3]).toContain('Awa Diallo;Septembre 2026;Publié;700;58,80;641,20;Publié le');
  });

  it('exporte le net à reverser calculé, pas le reversement déjà exécuté', async () => {
    renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsPageUnpaid } });
    await screen.findByRole('table', { name: 'Comptes rendus de gestion' }, SLOW);
    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));
    const content = String(vi.mocked(downloadCsv).mock.calls[0]?.[1]);
    expect(content.split('\r\n')[1]).toBe('Awa Diallo;Octobre 2026;Généré;700;58,80;636,20;—');
  });

  it('l’export est désactivé sans ligne et absent pour le gestionnaire', async () => {
    const empty = renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsEmpty } });
    await screen.findByText('Aucun compte rendu', undefined, SLOW);
    expect(screen.getByRole<HTMLButtonElement>('button', { name: 'Exporter' }).disabled).toBe(true);
    empty.unmount();
    renderReporting(<ReportsPage />, { [LIST]: { body: api.reportsPage } }, { role: 'manager' });
    await waitForTable();
    expect(screen.queryByRole('button', { name: 'Exporter' })).toBeNull();
  });
});
