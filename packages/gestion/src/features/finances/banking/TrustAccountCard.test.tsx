import { screen, within } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { TrustAccountCard } from './TrustAccountCard';
import * as api from './api/responses.fixtures';
import { bankingUrl, problem, renderBanking } from './testing';

const SLOW = { timeout: 4000 };
const accountsUrl = `GET ${bankingUrl('/accounts')}`;
const card = () => screen.findByRole('region', { name: 'Compte des mandants' }, SLOW);

describe('compte des mandants dans les réglages', () => {
  it('résume le seul compte de tiers actif, masqué, avec son dernier rapprochement', async () => {
    const reconciled = { ...api.accountTrust, last_reconciled_on: '2026-10-31' };
    const { container } = renderBanking(<TrustAccountCard />, { [accountsUrl]: { body: { data: [api.account, reconciled] } } }, { role: 'owner' });
    const region = await card();
    expect(await within(region).findByText('•••• 4521', {}, SLOW)).toBeTruthy();
    expect(within(region).getByText('31/10/2026')).toBeTruthy();
    expect(within(region).getByText('Conforme')).toBeTruthy();
    expect(norm(region.textContent)).not.toContain('0189');
    expect(within(region).getByRole('link', { name: 'Modifier le compte' })).toBeTruthy();
    await expectNoA11yViolations(container);
  });

  it('ne déclare rien conforme sans rapprochement validé et laisse le comptable consulter', async () => {
    renderBanking(<TrustAccountCard />, {}, { role: 'accountant' });
    const region = await card();
    expect(await within(region).findByText('Aucun rapprochement validé', {}, SLOW)).toBeTruthy();
    expect(within(region).queryByText('Conforme')).toBeNull();
    expect(within(region).getByRole('link', { name: 'Consulter les comptes bancaires' })).toBeTruthy();
  });

  it('distingue l’absence de compte d’une lecture en échec', async () => {
    renderBanking(<TrustAccountCard />, { [accountsUrl]: { body: { data: [api.account] } } }, { role: 'owner' });
    expect(await screen.findByText('Aucun compte des mandants n’est enregistré.', {}, SLOW)).toBeTruthy();
  });

  it('dit « non vérifiable » quand le serveur ne répond pas', async () => {
    renderBanking(<TrustAccountCard />, { [accountsUrl]: problem(503, 'unavailable') }, { role: 'owner' });
    expect(await screen.findByText('Le compte des mandants n’est pas vérifiable pour le moment.', {}, SLOW)).toBeTruthy();
  });

  it('n’interroge pas la banque pour un gestionnaire', async () => {
    const { calls } = renderBanking(<TrustAccountCard />, {}, { role: 'manager' });
    expect(await screen.findByText('La banque est réservée au titulaire, aux administrateurs et au comptable.', {}, SLOW)).toBeTruthy();
    expect(calls).toHaveLength(0);
  });
});
