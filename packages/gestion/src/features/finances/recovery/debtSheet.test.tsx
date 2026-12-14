import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { accountBody, DEBT_IDS, louisLeaseBody, reminderBody } from './api/debts.fixtures';
import { DebtSheetRoute } from './DebtSheetRoute';
import { recoveryUrl, renderRecovery } from './testing';
import type { MockRoute } from './api/testing';
import type { RecoveryRole } from './permissions';

const accountPath = recoveryUrl(`/debtors/${DEBT_IDS.louis}/account`);
const remindersPath = recoveryUrl('/reminders');
const search = `locataire=${DEBT_IDS.louis}`;

async function show(body: unknown = accountBody, extra: Record<string, MockRoute> = {}, role: RecoveryRole = 'manager') {
  const view = renderRecovery(<DebtSheetRoute id={DEBT_IDS.louisLease} fallback={<p>Fiche de l’échéance</p>} />, { [`GET ${accountPath}`]: { body }, ...extra }, { search, role });
  await screen.findByRole('region', { name: 'Synthèse de l’impayé' });
  return view;
}

const region = (name: string) => norm(screen.getByRole('region', { name }).textContent);
const withLease = (changes: Record<string, unknown>) => ({ data: { ...accountBody.data, leases: [{ ...louisLeaseBody, ...changes }] } });

describe('fiche impayé', () => {
  it('lit le compte du locataire pour ce bail et affiche la dette, la chronologie et le dossier', async () => {
    const { container, callsTo } = await show();

    expect(Object.fromEntries(callsTo('GET', accountPath)[0]?.search ?? [])).toEqual({ lease: DEBT_IDS.louisLease });
    const heading = norm(screen.getByRole('heading', { level: 1 }).textContent);
    expect(heading).toContain('Impayé, APT-7');
    expect(heading).toContain('Impayé, 15 jours');
    expect(heading).toContain('2 relances');
    expect(screen.getByText('Louis Petit · Famille Bernard · échéance du 01/11/2026 · 510 € dus', { normalizer: norm })).toBeTruthy();
    const summary = region('Synthèse de l’impayé');
    expect(summary).toContain('Depuis le 01/11/2026');
    expect(summary).toContain('Dernière le 08/11/2026');
    expect(summary).toContain('Mise en demeure à envoyer');
    const timeline = within(screen.getByRole('region', { name: 'Chronologie du dossier' })).getAllByRole('listitem').map((item) => norm(item.textContent));
    expect(timeline).toEqual([
      'Échéance non réglée01/11/2026 · 510 € restant dusImpayé',
      'Relance envoyée par notification05/11/2026 · Sophie DelmasRelance 1',
      'Relance envoyée par notification08/11/2026 · Sophie DelmasRelance 2',
      'Mise en demeure à envoyerProchaine étapeÀ faire',
    ]);
    const file = region('Dossier');
    expect(file).toContain('APT-7, 5 rue Vendôme');
    expect(file).toContain('460 € + 50 € de charges');
    expect(file).toContain('460 €, détenu');
    expect(region('Actions possibles')).toContain('1 garant : Michel Petit');
    await expectNoA11yViolations(container);
  });

  it('masque le garant quand le rôle ne peut pas le lire', async () => {
    await show(withLease({ guarantors: null }), {}, 'accountant');

    expect(region('Actions possibles')).not.toContain('garant');
    expect(screen.queryByRole('button', { name: 'Envoyer une relance' })).toBeNull();
    expect(screen.queryByRole('button', { name: /Ouvrir un dossier/ })).toBeNull();
  });

  it('relance ce seul bail après confirmation', async () => {
    const { callsTo } = await show(accountBody, { [`POST ${remindersPath}`]: { status: 201, body: reminderBody(['queued']) } });

    await userEvent.click(screen.getByRole('button', { name: 'Envoyer une relance' }));
    expect(callsTo('POST', remindersPath)).toHaveLength(0);
    await userEvent.click(await screen.findByRole('button', { name: 'Envoyer à 1 destinataire' }));

    await screen.findByRole('list', { name: 'Résultat par dossier' });
    expect(callsTo('POST', remindersPath)[0]?.body).toEqual({ targets: [{ lease_id: DEBT_IDS.louisLease, party_id: DEBT_IDS.louis }] });
  });

  it('propose d’ouvrir le dossier avec les créances du bail', async () => {
    await show();

    await userEvent.click(screen.getByRole('button', { name: 'Ouvrir un dossier, plan d’apurement' }));

    expect(await screen.findByRole('dialog')).toBeTruthy();
  });

  it('signale l’échec de lecture', async () => {
    renderRecovery(<DebtSheetRoute id={DEBT_IDS.louisLease} fallback={null} />, { [`GET ${accountPath}`]: { status: 404, body: { status: 404, code: 'recovery_lease_not_of_debtor' } } }, { search });

    await waitFor(() => { expect(screen.getByRole('alert').textContent).toContain('Ce locataire n’a pas ce bail.'); });
  });

  it('garde la fiche de l’échéance quand l’adresse ne désigne pas de locataire', () => {
    const { calls } = renderRecovery(<DebtSheetRoute id={DEBT_IDS.louisLease} fallback={<p>Fiche de l’échéance</p>} />, {});

    expect(screen.getByText('Fiche de l’échéance')).toBeTruthy();
    expect(calls).toHaveLength(0);
  });
});
