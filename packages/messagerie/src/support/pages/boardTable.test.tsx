import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { fakeSupportSource, renderSupport, summaryOf } from '../../../test/support';
import { SECOND_TICKET_ID, TICKET_ID } from '../testing';
import { SupportRequestsPage } from './BoardPage';

const THIRD_TICKET_ID = '0193a5e1-0000-7000-8000-0000000001a3';

const source = () =>
  fakeSupportSource({
    listTickets: () =>
      Promise.resolve([
        summaryOf({
          id: SECOND_TICKET_ID,
          reference: 'SUP-2026-0002',
          subject: 'Export FEC : colonnes en trop',
          category: 'documents',
          status: 'waiting',
          created_at: '2026-11-12T09:00:00+00:00',
          updated_at: '2026-11-13T09:00:00+00:00',
          requester_last_read_at: '2026-11-12T09:00:00+00:00',
        }),
        summaryOf({
          id: TICKET_ID,
          subject: 'Import de relevé CIC impossible',
          category: 'billing',
          status: 'open',
          created_at: '2026-11-04T09:00:00+00:00',
          updated_at: '2026-11-05T09:00:00+00:00',
        }),
        summaryOf({
          id: THIRD_TICKET_ID,
          reference: 'SUP-2026-0003',
          subject: 'Ajouter un second compte bancaire',
          category: 'account',
          status: 'resolved',
          created_at: '2026-10-18T09:00:00+00:00',
          updated_at: '2026-10-20T09:00:00+00:00',
          requester_last_read_at: '2026-10-20T09:00:00+00:00',
        }),
      ]),
  });

const renderTable = () => renderSupport(<SupportRequestsPage layout="table" title="Support" subtitle="Vos demandes au support d’eGuardImmo et leurs réponses." />, { source: source(), space: 'organization' });

const rowsOf = (table: HTMLElement) => within(table).getAllByRole('row').slice(1);

function rowAt(table: HTMLElement, index: number): HTMLElement {
  const row = rowsOf(table)[index];
  if (row === undefined) throw new Error(`Ligne ${String(index)} absente`);
  return row;
}

describe('liste des demandes en tableau', () => {
  it('affiche le titre, les onglets avec leur total et les colonnes de la planche', async () => {
    const { container } = renderTable();

    const table = await screen.findByRole('table', { name: 'Mes demandes' });
    expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Support3');
    expect(screen.getByText('Vos demandes au support d’eGuardImmo et leurs réponses.')).toBeTruthy();
    expect(within(screen.getByRole('navigation', { name: 'Fil d’Ariane' })).getByText('Support')).toBeTruthy();
    expect(screen.getAllByRole('tab')).toHaveLength(2);
    expect(within(table).getByRole('columnheader', { name: /Créée le/ }).getAttribute('aria-sort')).toBe('descending');
    expect(screen.getByText('Affichage de 1 à 2 sur 2')).toBeTruthy();
    expect(within(table).getAllByRole('columnheader').map((header) => header.textContent)).toEqual([
      'Sujet',
      'Catégorie',
      'Créée le',
      'Dernier échange',
      'État',
      'Actions',
    ]);
    expect(screen.getByRole('tab', { name: /Ouvertes/ }).textContent).toContain('2');
    expect(screen.getByRole('tab', { name: /Clôturées/ }).textContent).toContain('1');
    expect(screen.getByRole('tab', { name: /Ouvertes/ }).getAttribute('aria-selected')).toBe('true');
    await expectNoA11yViolations(container);
  });

  it('montre par ligne la catégorie, la date, le dernier échange et l’état', async () => {
    renderTable();
    const table = await screen.findByRole('table', { name: 'Mes demandes' });

    const fec = rowAt(table, 0);
    const cic = rowAt(table, 1);
    expect(within(fec).getByRole('rowheader').textContent).toContain('Export FEC : colonnes en trop');
    const fecCells = within(fec).getAllByRole('cell').map((cell) => cell.textContent);
    expect(fecCells.slice(0, 4)).toEqual(['Documents', '12/11/2026', 'Réponse du support le 13/11', 'Réponse reçue']);
    const cicCells = within(cic).getAllByRole('cell').map((cell) => cell.textContent);
    expect(cicCells.slice(0, 4)).toEqual(['Facturation', '04/11/2026', 'vous, le 05/11', 'En attente']);
  });

  it('sépare les demandes ouvertes et clôturées, et filtre les réponses à lire', async () => {
    renderTable();
    const user = userEvent.setup();
    await screen.findByRole('table', { name: 'Mes demandes' });
    expect(screen.queryByText('Ajouter un second compte bancaire')).toBeNull();

    await user.click(screen.getByRole('tab', { name: /Clôturées/ }));
    const closed = screen.getByRole('table', { name: 'Mes demandes' });
    expect(rowsOf(closed)).toHaveLength(1);
    expect(within(closed).getByText('clôturée le 20/10')).toBeTruthy();
    expect(within(closed).getByText('Clôturé')).toBeTruthy();

    await user.click(screen.getByRole('tab', { name: /Ouvertes/ }));
    await user.click(screen.getByRole('button', { name: /Plus de filtres/ }));
    await user.click(await screen.findByRole('checkbox', { name: /Réponses à lire/ }));
    const unread = screen.getByRole('table', { name: 'Mes demandes' });
    expect(rowsOf(unread)).toHaveLength(1);
    expect(within(unread).getByText(/Réponse non lue/)).toBeTruthy();
    expect(within(unread).getByText(/Export FEC/)).toBeTruthy();
  });

  it('recherche sur le sujet sans tenir compte des accents ni de la casse', async () => {
    renderTable();
    const user = userEvent.setup();
    await screen.findByRole('table', { name: 'Mes demandes' });

    await user.type(screen.getByRole('searchbox', { name: 'Sujet' }), 'RELEVE cic');
    expect(rowsOf(screen.getByRole('table', { name: 'Mes demandes' }))).toHaveLength(1);
    expect(screen.getByText('Import de relevé CIC impossible')).toBeTruthy();
    expect(screen.queryByText('Export FEC : colonnes en trop')).toBeNull();
    expect(screen.getByText('1 résultat')).toBeTruthy();

    await user.clear(screen.getByRole('searchbox', { name: 'Sujet' }));
    await user.type(screen.getByRole('searchbox', { name: 'Sujet' }), 'introuvable');
    expect(screen.getByText('Aucune demande ne correspond à ces filtres')).toBeTruthy();
    expect(screen.getByText('0 résultat')).toBeTruthy();
  });

  it('filtre par catégorie et par état', async () => {
    renderTable();
    const user = userEvent.setup();
    await screen.findByRole('table', { name: 'Mes demandes' });
    expect(screen.getByText('2 résultats')).toBeTruthy();

    await user.click(screen.getByRole('button', { name: 'Catégorie' }));
    await user.click(await screen.findByRole('checkbox', { name: 'Facturation' }));
    expect(rowsOf(screen.getByRole('table', { name: 'Mes demandes' }))).toHaveLength(1);
    expect(screen.getByText('Import de relevé CIC impossible')).toBeTruthy();

    await user.click(screen.getByRole('button', { name: 'Fermer' }));
    await user.click(screen.getByRole('button', { name: 'Tout effacer' }));
    await user.click(screen.getByRole('button', { name: 'État' }));
    await user.click(await screen.findByRole('checkbox', { name: 'Réponse reçue' }));
    expect(rowsOf(screen.getByRole('table', { name: 'Mes demandes' }))).toHaveLength(1);
    expect(screen.getByText('Export FEC : colonnes en trop')).toBeTruthy();
  });

  it('retire le filtre d’état quand on change d’onglet', async () => {
    renderTable();
    const user = userEvent.setup();
    await screen.findByRole('table', { name: 'Mes demandes' });

    await user.click(screen.getByRole('button', { name: 'État' }));
    await user.click(await screen.findByRole('checkbox', { name: 'En attente' }));
    await user.click(screen.getByRole('button', { name: 'Fermer' }));
    await user.click(screen.getByRole('tab', { name: /Clôturées/ }));

    expect(screen.queryByRole('region', { name: 'Filtres actifs' })).toBeNull();
    expect(rowsOf(screen.getByRole('table', { name: 'Mes demandes' }))).toHaveLength(1);
  });

  it('trie par sujet, masque une colonne et transmet les filtres aux vues enregistrées', async () => {
    renderSupport(
      <SupportRequestsPage
        layout="table"
        title="Support"
        savedViews={(filters, apply) => (
          <button type="button" onClick={() => { apply({ tab: 'closed', category: 'inconnue' }); }}>
            Vue {String(filters.tab)}
          </button>
        )}
      />,
      { source: source(), space: 'organization' },
    );
    const user = userEvent.setup();
    await screen.findByRole('table', { name: 'Mes demandes' });

    await user.click(screen.getByRole('button', { name: 'Sujet' }));
    expect(within(rowAt(screen.getByRole('table', { name: 'Mes demandes' }), 0)).getByRole('rowheader').textContent).toContain('Export FEC');
    await user.click(screen.getByRole('button', { name: 'Sujet' }));
    expect(within(rowAt(screen.getByRole('table', { name: 'Mes demandes' }), 0)).getByRole('rowheader').textContent).toContain('Import de relevé');

    await user.click(screen.getByRole('button', { name: 'Colonnes affichées' }));
    await user.click(await screen.findByRole('checkbox', { name: 'Catégorie' }));
    expect(within(screen.getByRole('table', { name: 'Mes demandes' })).queryByRole('columnheader', { name: 'Catégorie' })).toBeNull();
    await user.keyboard('{Escape}');

    await user.click(screen.getByRole('button', { name: 'Vue open' }));
    expect(screen.getByRole('tab', { name: /Clôturées/ }).getAttribute('aria-selected')).toBe('true');
    expect(screen.getByRole('button', { name: 'Vue closed' })).toBeTruthy();
    expect(screen.getByText('Ajouter un second compte bancaire')).toBeTruthy();
  });

  it('ouvre la demande au clic sur la ligne, au clavier par le sujet et par le menu d’actions', async () => {
    const { navigate } = renderTable();
    const user = userEvent.setup();
    const table = await screen.findByRole('table', { name: 'Mes demandes' });
    const fec = rowAt(table, 0);
    const cic = rowAt(table, 1);

    await user.click(within(fec).getByText('Réponse reçue'));
    expect(navigate).toHaveBeenCalledWith(`/support/${SECOND_TICKET_ID}`);

    const subject = within(cic).getByRole('link', { name: 'Import de relevé CIC impossible' });
    expect(subject.getAttribute('href')).toBe(`/support/${TICKET_ID}`);
    await user.click(subject);
    expect(navigate).toHaveBeenCalledTimes(1);

    await user.click(within(cic).getByRole('button', { name: 'Plus d’actions pour Import de relevé CIC impossible' }));
    await user.click(await screen.findByRole('menuitem', { name: 'Ouvrir la demande' }));
    expect(navigate).toHaveBeenCalledTimes(2);
    expect(navigate).toHaveBeenLastCalledWith(`/support/${TICKET_ID}`);
  });

  it('garde la liste d’origine sans l’option de mise en page', async () => {
    renderSupport(<SupportRequestsPage />, { source: source() });

    expect(await screen.findByRole('list', { name: 'Mes demandes' })).toBeTruthy();
    expect(screen.queryByRole('table')).toBeNull();
    expect(screen.getByRole('heading', { level: 1, name: 'Mes demandes au support' })).toBeTruthy();
  });
});
