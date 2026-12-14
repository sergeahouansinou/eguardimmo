import { screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { accountBody, DEBT_IDS, louisLeaseBody, reminderBody } from '../../finances/recovery/api/debts.fixtures';
import type { MockRoute } from '../../finances/recovery/api/testing';
import type { RecoveryRole } from '../../finances/recovery/permissions';
import { recoveryUrl, renderRecovery } from '../../finances/recovery/testing';
import { TenantAccountPage } from './TenantAccountPage';

const accountPath = recoveryUrl(`/debtors/${DEBT_IDS.louis}/account`);
const remindersPath = recoveryUrl('/reminders');

const page = (
  <TenantAccountPage
    partyId={DEBT_IDS.louis}
    partyName="Louis Petit"
    lead={<span aria-hidden="true">LP</span>}
    frame={(content, tabExtra) => (
      <>
        <p data-testid="onglet">Compte et dette{tabExtra}</p>
        {content}
      </>
    )}
    statement={<button type="button">Relevé de compte</button>}
    ledger={<p>Grand livre du locataire</p>}
  />
);

async function show(body: unknown = accountBody, extra: Record<string, MockRoute> = {}, role: RecoveryRole = 'manager') {
  const view = renderRecovery(page, { [`GET ${accountPath}`]: { body }, ...extra }, { role });
  await screen.findByRole('region', { name: 'Synthèse du compte' });
  return view;
}

const region = (name: string) => norm(screen.getByRole('region', { name }).textContent);

describe('compte et dette du locataire, en-tête et encarts', () => {
  it('affiche la situation, les indicateurs, la composition, les étapes et les garanties', async () => {
    const { container, callsTo } = await show();

    expect(callsTo('GET', accountPath)[0]?.search.has('lease')).toBe(false);
    expect(norm(screen.getByRole('heading', { level: 1 }).textContent)).toContain('Louis Petit');
    expect(screen.getByText('Impayé, 15 jours')).toBeTruthy();
    expect(screen.getByText('Locataire depuis le 01/04/2026 · APT-7, 5 rue Vendôme, 69006 Lyon · mandant Famille Bernard', { normalizer: norm })).toBeTruthy();
    const summary = region('Synthèse du compte');
    expect(summary).toContain('510 €échéance du 01/11/2026');
    expect(summary).toContain('le 02/10/2026, virement');
    expect(summary).toContain('le 01/12/2026');
    expect(summary).toContain('88 %7 échéances sur 8');
    expect(norm(screen.getByTestId('onglet').textContent)).toBe('Compte et dette510 €');
    expect(region('Composition de la dette')).toContain('Échéance du 01/11/2026Loyer 460 € + provisions 50 € · 15 jours510 €');
    expect(region('Composition de la dette')).toContain('Total dû510 €');
    expect(region('Prochaines étapes')).toContain('Mise en demeure à envoyer');
    expect(region('Garanties')).toContain('460 €');
    expect(region('Garanties')).toContain('Michel Petit');
    expect(region('Garanties')).toContain('valide jusqu’au 31/03/2027');
    expect(screen.getByText('Grand livre du locataire')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Enregistrer un paiement' }).getAttribute('href')).toContain(DEBT_IDS.louisLease);
    await expectNoA11yViolations(container);
  });

  it('propose la relance quand c’est la prochaine étape, avec confirmation avant envoi', async () => {
    const body = { data: { ...accountBody.data, leases: [{ ...louisLeaseBody, next_step: 'second_reminder' }] } };
    const { callsTo } = await show(body, { [`POST ${remindersPath}`]: { status: 201, body: reminderBody(['queued']) } });

    await userEvent.click(screen.getByRole('button', { name: 'Relancer, bail BL-2026-0007' }));
    expect(callsTo('POST', remindersPath)).toHaveLength(0);
    await userEvent.click(await screen.findByRole('button', { name: 'Envoyer à 1 destinataire' }));

    await screen.findByRole('list', { name: 'Résultat par dossier' });
    expect(callsTo('POST', remindersPath)).toHaveLength(1);
  });

  it('pour le comptable, sans paiement ni relance ni garant', async () => {
    const body = { data: { ...accountBody.data, leases: [{ ...louisLeaseBody, guarantors: null, next_step: 'second_reminder' }] } };
    await show(body, {}, 'accountant');

    expect(screen.queryByRole('link', { name: 'Enregistrer un paiement' })).toBeNull();
    expect(screen.queryByRole('button', { name: /^Relancer/ })).toBeNull();
    expect(region('Garanties')).not.toContain('Garant :');
    expect(region('Garanties')).not.toContain('Michel Petit');
  });

  it('garde le grand livre quand la situation ne peut pas être lue, sans inventer de solde', async () => {
    renderRecovery(page, { [`GET ${accountPath}`]: { status: 500, body: { detail: 'panne' } } });

    await waitFor(() => { expect(screen.getAllByRole('alert').length).toBeGreaterThan(0); });
    expect(screen.getByText('Grand livre du locataire')).toBeTruthy();
    expect(screen.queryByRole('region', { name: 'Synthèse du compte' })).toBeNull();
    expect(screen.queryByText('À jour')).toBeNull();
  });
});
