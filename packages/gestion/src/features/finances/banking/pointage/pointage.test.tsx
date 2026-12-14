import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../../test/axe';
import { norm } from '../../../../../test/lots';
import * as api from '../api/responses.fixtures';
import type { MockRoute } from '../api/testing';
import { bankingUrl, problem, renderBanking } from '../testing';
import { PointagePage } from './PointagePage';

const SLOW = { timeout: 4000 };
const linesUrl = bankingUrl('/lines');
const acceptUrl = bankingUrl('/suggestions/accept');

const overview = {
  data: {
    account: { id: api.IDS.account, label: 'Compte courant agence', bank_name: 'CIC', last4: '4521', ledger_role: 'trust_bank', currency: 'EUR' },
    balance_as_of: '2026-03-31',
    bank_balance: api.eur(2431840),
    bank_balance_source: 'statement',
    book_balance: api.eur(2430640),
    gap: api.eur(-1200),
    counts: { unmatched: 7, suggested: 1, matched: 64, ignored: 2, reconciliations: 3 },
    last_statement: { id: api.IDS.statement, period_from: '2026-03-01', period_to: '2026-03-31', source: 'aggregator', imported_at: '2026-04-02T08:00:00+00:00' },
    last_reconciled_on: '2026-02-28',
  },
};

const proposed = { ...api.lineFaible, suggestion: { ...api.suggestionExact, statement_line_id: api.IDS.lineC, action: 'match' }, book_lines: [{ ...api.bookLine, relation: 'suggestion' }] };
const page = (data: unknown[], total = data.length, next: string | null = null) => ({ data, links: {}, meta: { next_cursor: next, total } });

const routes = (lines: MockRoute = { body: page([proposed, api.lineFrais, api.lineLoyer], 7) }): Record<string, MockRoute> => ({
  [`GET ${linesUrl}`]: lines,
  [`GET ${bankingUrl('/overview')}`]: { body: overview },
});

describe('rapprochement : relevé face aux écritures', () => {
  it('affiche la synthèse, les compteurs et chaque ligne face à son écriture, sans import automatique', async () => {
    const { container, calls } = renderBanking(<PointagePage />, routes());
    const list = await screen.findByRole('list', { name: 'Relevé bancaire et écritures de l’agence' }, SLOW);
    expect(within(list).getByText('Loyer mars Dupuis')).toBeTruthy();
    expect(norm(within(list).getByRole('listitem', { name: /FRAIS TENUE DE COMPTE/ }).textContent)).toContain('Aucune écriture');
    await waitFor(() => { expect(norm(screen.getByRole('region', { name: 'Solde comptable' }).textContent)).toContain('écart'); }, SLOW);
    expect(norm(screen.getByRole('region', { name: 'Solde bancaire' }).textContent)).toContain('compte des mandants, CIC ••4521');
    expect(norm(screen.getByRole('button', { name: /À rapprocher/ }).textContent)).toContain('dont 1 suggestion');
    expect(screen.getByRole('tab', { name: /Rapprochées/ }).textContent).toContain('64');
    expect(document.body.textContent.toLowerCase()).not.toContain('import automatique');
    expect(screen.getByText('Affichage de 1 à 3 sur 7')).toBeTruthy();
    const call = calls.find((item) => item.path === linesUrl);
    expect(Object.fromEntries(call?.search ?? [])).toMatchObject({ state: 'unmatched', include: 'book', per_page: '25', account_id: api.IDS.account });
    await expectNoA11yViolations(container);
  });

  it('valide une proposition après confirmation seulement', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderBanking(<PointagePage />, {
      ...routes(),
      [`POST ${acceptUrl}`]: { body: { data: { accepted: [{ suggestion_id: api.IDS.suggestionA, match_id: api.IDS.match }], skipped: [], replayed: false } } },
    });
    await user.click(await screen.findByRole('button', { name: 'Valider la proposition pour la ligne du 09/03/2026' }, SLOW));
    expect(callsTo('POST', acceptUrl)).toHaveLength(0);
    await user.click(within(await screen.findByRole('dialog')).getByRole('button', { name: 'Valider la proposition' }));
    await waitFor(() => { expect(callsTo('POST', acceptUrl)).toHaveLength(1); }, SLOW);
  });

  it('envoie la recherche et le montant en unités mineures', async () => {
    const user = userEvent.setup();
    const { calls } = renderBanking(<PointagePage />, routes());
    await screen.findByRole('list', { name: 'Relevé bancaire et écritures de l’agence' }, SLOW);
    await user.type(screen.getByRole('searchbox', { name: 'Rechercher une ligne du relevé' }), 'assurance');
    await user.click(screen.getByRole('button', { name: 'Montant' }));
    await user.type(await screen.findByLabelText('Montant minimum'), '12,00');
    await waitFor(() => {
      const last = calls.filter((item) => item.path === linesUrl).at(-1);
      expect(last?.search.get('q')).toBe('assurance');
      expect(last?.search.get('amount_min')).toBe('1200');
    }, SLOW);
  });

  it('garde les frais bancaires, le pointage manuel et l’onglet Ignorées', async () => {
    const user = userEvent.setup();
    renderBanking(<PointagePage />, routes((call) => ({ body: page(call.search.get('state') === 'ignored' ? [api.lineIgnored] : [api.lineFrais]) })));
    expect(await screen.findByRole('button', { name: 'Créer les frais bancaires de la ligne du 12/03/2026' }, SLOW)).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Pointer la ligne du 12/03/2026 avec des écritures' })).toBeTruthy();
    await user.click(screen.getByRole('tab', { name: /Ignorées/ }));
    expect(await screen.findByRole('button', { name: 'Restaurer la ligne du 16/03/2026' }, SLOW)).toBeTruthy();
  });

  it('renvoie aux états de rapprochement, à l’import, aux relevés et aux comptes', async () => {
    const user = userEvent.setup();
    const { push } = renderBanking(<PointagePage />, routes());
    await screen.findByRole('list', { name: 'Relevé bancaire et écritures de l’agence' }, SLOW);
    expect(screen.getByRole('link', { name: 'Importer un relevé' }).getAttribute('href')).toBe('/finances/banque/import');
    expect(screen.getByRole('link', { name: 'Relevés' }).getAttribute('href')).toBe('/finances/banque/releves');
    expect(screen.getByRole('link', { name: 'Comptes bancaires' }).getAttribute('href')).toBe('/finances/banque/comptes');
    await user.click(screen.getByRole('tab', { name: /États de rapprochement/ }));
    expect(push).toHaveBeenCalledWith('/finances/banque/etats');
  });

  it('affiche les pannes sans les maquiller', async () => {
    renderBanking(<PointagePage />, { [`GET ${linesUrl}`]: problem(503, 'banking_unavailable'), [`GET ${bankingUrl('/overview')}`]: problem(503, 'banking_unavailable') });
    expect(await screen.findByText(/Impossible de charger les lignes/, {}, SLOW)).toBeTruthy();
    expect(await screen.findByText(/Soldes non vérifiables/, {}, SLOW)).toBeTruthy();
  });

  it('reste fermé au gestionnaire, sans appel', async () => {
    const { calls } = renderBanking(<PointagePage />, routes(), { role: 'manager' });
    expect(await screen.findByText('Banque indisponible pour ce compte', {}, SLOW)).toBeTruthy();
    expect(calls).toHaveLength(0);
  });
});
