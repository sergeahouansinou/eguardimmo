import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import * as api from './api/responses.fixtures';
import { LibraryPage } from './LibraryPage';
import { filesUrl, libraryUrl, renderLibrary } from './testing';

beforeEach(() => {
  vi.stubGlobal('URL', Object.assign(URL, { createObjectURL: vi.fn(() => 'blob:file'), revokeObjectURL: vi.fn() }));
  vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(() => undefined);
});
afterEach(() => {
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
});

const registerUrl = `/api/v1/org/${api.IDS.org}/reporting/documents`;
const list = (body: unknown = api.libraryRegisterPage()) => ({ [`GET ${registerUrl}`]: { body } });
const table = () => screen.findByRole('table', { name: 'Documents de la bibliothèque' });
const rowOf = (name: string): HTMLElement => {
  const row = within(screen.getByRole('table', { name: 'Documents de la bibliothèque' })).getAllByRole('row').find((candidate) => candidate.textContent.includes(name));
  if (!row) throw new Error(`Ligne « ${name} » absente`);
  return row;
};
const openActions = async (name: string) => {
  await userEvent.click(within(rowOf(name)).getByRole('button', { name: `Plus d’actions, ${name}` }));
};
const action = async (name: string, label: string) => {
  await openActions(name);
  await userEvent.click(await screen.findByRole('menuitem', { name: label }));
};
const MANDATE = 'Mandat de gestion M-2026-0012.pdf';

describe('liste de la bibliothèque', () => {
  it('suit la planche : onglets avec compteurs, colonnes, partage et état d’analyse', async () => {
    const { container, callsTo } = renderLibrary(<LibraryPage />, list());
    await table();

    expect(within(await table()).getAllByRole('columnheader').map((header) => header.textContent)).toEqual(['Fichier', 'Rattaché à', 'Catégorie', 'Partage', 'Taille', 'Date', 'Actions']);
    expect(screen.getByRole('tab', { name: /^Actifs/ }).textContent).toContain('64');
    expect(screen.getByRole('tab', { name: /^Archives/ }).textContent).toContain('12');
    const cells = within(rowOf(MANDATE)).getAllByRole('cell').map((cell) => cell.textContent);
    expect(cells.slice(1, 6)).toEqual(['M-2026-0012', 'Mandat', 'Mandant', '47 Ko', '18/11/2026']);
    expect(rowOf('Diagnostic gaz.pdf').textContent).toContain('Aucun objet');
    expect(rowOf('Diagnostic gaz.pdf').textContent).toContain('Interne');
    expect(rowOf('Diagnostic gaz.pdf').textContent).toContain('Contrôle annuel');
    expect(rowOf('Diagnostic gaz.pdf').textContent).toContain('Analyse en cours');
    expect(rowOf('Façade.jpg').textContent).toContain('Fichier non sain');
    expect(rowOf('Façade.jpg').textContent).toContain('Locataire');
    const [first] = callsTo('GET', registerUrl);
    expect(Object.fromEntries(first?.search ?? [])).toEqual({ view: 'active', sort: 'filed_on', direction: 'desc', page: '1', per_page: '25' });
    await expectNoA11yViolations(container);
  });

  it('ne propose le téléchargement qu’aux fichiers sains', async () => {
    renderLibrary(<LibraryPage />, list());
    await table();
    await openActions('Façade.jpg');
    expect(await screen.findByRole('menuitem', { name: 'Archiver' })).toBeTruthy();
    expect(screen.queryByRole('menuitem', { name: 'Télécharger' })).toBeNull();
  });

  it('filtre, cherche, trie et change d’onglet côté serveur', async () => {
    const { callsTo } = renderLibrary(<LibraryPage />, list());
    await table();
    const sent = (key: string, value: string) => waitFor(() => { expect(callsTo('GET', registerUrl).some((call) => call.search.get(key) === value)).toBe(true); });

    await userEvent.click(screen.getByRole('button', { name: 'Catégorie' }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Devis' }));
    await sent('kind', 'quote');
    await userEvent.keyboard('{Escape}');
    await userEvent.click(screen.getByRole('button', { name: 'Rattaché à' }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'M-2026-0012 (mandat)' }));
    await sent('subject_type', 'mandate');
    await sent('subject_id', api.IDS.mandate);
    await userEvent.keyboard('{Escape}');
    await userEvent.click(screen.getByRole('button', { name: 'Partage' }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Interne' }));
    await sent('sharing', 'internal');
    await userEvent.keyboard('{Escape}');
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher un document' }), 'gaz');
    await sent('q', 'gaz');
    await userEvent.click(within(await table()).getByRole('button', { name: 'Taille' }));
    await sent('sort', 'size');
    await userEvent.click(screen.getByRole('tab', { name: /^Archives/ }));
    await sent('view', 'archived');
  });

  it('demande la page suivante au serveur', async () => {
    const { callsTo } = renderLibrary(<LibraryPage />, {
      [`GET ${registerUrl}`]: ({ search }) => ({ body: api.libraryRegisterPage([api.registerMandate], { total: 2, last_page: 2, page: Number(search.get('page')), per_page: 1 }) }),
    });
    await table();
    await userEvent.click(screen.getByRole('button', { name: 'Page suivante' }));
    await waitFor(() => { expect(callsTo('GET', registerUrl).some((call) => call.search.get('page') === '2')).toBe(true); });
  });

  it('affiche l’état vide avec l’invitation à déposer', async () => {
    renderLibrary(<LibraryPage />, list(api.libraryRegisterPage([])));
    expect(await screen.findByText('Aucun document dans la bibliothèque')).toBeTruthy();
    expect(screen.getAllByRole('link', { name: 'Ajouter un document' }).length).toBeGreaterThan(0);
  });

  it('propose de réinitialiser quand les filtres ne ramènent rien', async () => {
    renderLibrary(<LibraryPage />, { [`GET ${registerUrl}`]: ({ search }) => ({ body: api.libraryRegisterPage(search.get('q') === 'zzz' ? [] : [api.registerMandate]) }) });
    await table();
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher un document' }), 'zzz');
    await userEvent.click(await screen.findByRole('button', { name: 'Réinitialiser les filtres' }));
    expect(await table()).toBeTruthy();
  });

  it('signale l’erreur serveur et recharge au clic sur Réessayer', async () => {
    let attempts = 0;
    renderLibrary(<LibraryPage />, {
      [`GET ${registerUrl}`]: () => {
        attempts += 1;
        return attempts === 1 ? { status: 403, body: api.problemForbidden } : { body: api.libraryRegisterPage() };
      },
    });

    expect(await screen.findByText('La bibliothèque n’a pas pu être chargée')).toBeTruthy();
    expect(screen.queryByRole('table', { name: 'Documents de la bibliothèque' })).toBeNull();
    await userEvent.click(screen.getByRole('button', { name: 'Réessayer' }));

    expect(await table()).toBeTruthy();
    expect(attempts).toBe(2);
  });

  it('cache au comptable le partage, l’archivage et le dépôt', async () => {
    const rows = [{ ...api.registerMandate, sharing: null }];
    renderLibrary(<LibraryPage />, list(api.libraryRegisterPage(rows)), { role: 'accountant' });
    const grid = await table();
    expect(within(grid).queryByRole('columnheader', { name: 'Partage' })).toBeNull();
    expect(screen.queryByRole('button', { name: 'Partage' })).toBeNull();
    expect(screen.queryByRole('link', { name: 'Ajouter un document' })).toBeNull();
    await openActions(MANDATE);
    expect(await screen.findByRole('menuitem', { name: 'Télécharger' })).toBeTruthy();
    expect(screen.queryByRole('menuitem', { name: 'Archiver' })).toBeNull();
  });

  it('télécharge un fichier sain par le flux générique de fichiers', async () => {
    const downloadPath = filesUrl(`/${api.IDS.mandateFile}/download`);
    const { callsTo } = renderLibrary(<LibraryPage />, { ...list(), [`GET ${downloadPath}`]: { file: { content: '%PDF-1.4', type: 'application/pdf' } } });
    await table();

    await action(MANDATE, 'Télécharger');

    await waitFor(() => { expect(callsTo('GET', downloadPath)).toHaveLength(1); });
  });

  it('signale document_not_clean au téléchargement', async () => {
    const downloadPath = filesUrl(`/${api.IDS.mandateFile}/download`);
    renderLibrary(<LibraryPage />, { ...list(), [`GET ${downloadPath}`]: { status: 409, body: api.problemNotClean } });
    await table();

    await action(MANDATE, 'Télécharger');

    expect(await screen.findByText('Téléchargement impossible')).toBeTruthy();
    expect(screen.getByText(/n’a pas fini son analyse antivirus/)).toBeTruthy();
  });
});

describe('archivage et restauration', () => {
  const archivePath = libraryUrl(`/${api.IDS.mandateEntry}/archive`);

  it('demande confirmation, n’archive pas en cas d’annulation', async () => {
    const { callsTo } = renderLibrary(<LibraryPage />, list());
    await table();

    await action(MANDATE, 'Archiver');
    const dialog = await screen.findByRole('dialog', { name: 'Archiver ce document ?' });
    expect(dialog.textContent).toContain('Rien n’est supprimé');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Annuler' }));

    await waitFor(() => { expect(screen.queryByRole('dialog')).toBeNull(); });
    expect(callsTo('POST', archivePath)).toHaveLength(0);
  });

  it('archive après confirmation puis recharge la liste', async () => {
    let archived = false;
    const { callsTo } = renderLibrary(<LibraryPage />, {
      [`GET ${registerUrl}`]: () => ({ body: api.libraryRegisterPage(archived ? [api.registerPending] : [api.registerMandate, api.registerPending]) }),
      [`POST ${archivePath}`]: () => {
        archived = true;
        return { body: { data: { ...api.mandateEntry, archived_at: '2026-11-20T08:00:00+00:00', lock_version: 2 } } };
      },
    });
    await table();

    await action(MANDATE, 'Archiver');
    await userEvent.click(within(await screen.findByRole('dialog')).getByRole('button', { name: 'Archiver' }));

    expect(await screen.findByText('Document archivé')).toBeTruthy();
    await waitFor(() => { expect(screen.queryByText(MANDATE, { selector: 'b' })).toBeNull(); });
    expect(callsTo('POST', archivePath)).toHaveLength(1);
  });

  it('affiche library_document_not_found si le document a disparu', async () => {
    renderLibrary(<LibraryPage />, { ...list(), [`POST ${archivePath}`]: { status: 404, body: api.problemNotFound } });
    await table();

    await action(MANDATE, 'Archiver');
    await userEvent.click(within(await screen.findByRole('dialog')).getByRole('button', { name: 'Archiver' }));

    expect(await screen.findByText('Archivage impossible')).toBeTruthy();
    expect(screen.getByText(/n’existe pas ou n’est plus dans la bibliothèque/)).toBeTruthy();
  });

  it('restaure un document archivé', async () => {
    const restorePath = libraryUrl(`/${api.IDS.archivedEntry}/archive`);
    const { callsTo } = renderLibrary(<LibraryPage />, {
      [`GET ${registerUrl}`]: ({ search }) => ({ body: api.libraryRegisterPage(search.get('view') === 'archived' ? [api.registerArchived] : [api.registerMandate]) }),
      [`DELETE ${restorePath}`]: { body: { data: { ...api.archivedEntry, archived_at: null, lock_version: 3 } } },
    });
    await table();
    await userEvent.click(screen.getByRole('tab', { name: /^Archives/ }));
    await screen.findByText('Ancien règlement.pdf');

    await action('Ancien règlement.pdf', 'Restaurer');

    expect(await screen.findByText('Document restauré')).toBeTruthy();
    expect(callsTo('DELETE', restorePath)).toHaveLength(1);
  });
});

describe('page Documents composée', () => {
  it('conserve la liste des justificatifs de conformité sous la bibliothèque', async () => {
    renderLibrary(<LibraryPage />, list());
    expect(await screen.findByRole('heading', { level: 1, name: 'Documents' })).toBeTruthy();
    expect(screen.getByRole('region', { name: 'Liste des documents' })).toBeTruthy();
    expect(screen.getByRole('heading', { level: 2, name: 'Justificatifs de conformité' })).toBeTruthy();
    expect(await screen.findByText('Aucun justificatif de conformité')).toBeTruthy();
  });
});
