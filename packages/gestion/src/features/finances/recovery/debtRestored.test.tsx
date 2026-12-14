import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { norm } from '../../../../test/lots';
import { accountBody, DEBT_IDS, debtsBody, eur, louisLeaseBody } from './api/debts.fixtures';
import * as api from './api/responses.fixtures';
import type { MockRoute } from './api/testing';
import { DebtSheetRoute } from './DebtSheetRoute';
import { DebtsRoute } from './DebtsRoute';
import type { RecoveryRole } from './permissions';
import { recoveryUrl, renderRecovery, unpaidRoutes } from './testing';

const accountPath = recoveryUrl(`/debtors/${DEBT_IDS.louis}/account`);
const openPath = recoveryUrl('/cases');
const invoiceId = '01a26941-0006-7000-8000-000000000002';

const invoice = {
  ...louisLeaseBody.receivables[0],
  type: 'invoice',
  item_id: invoiceId,
  reference: 'FAC-2026-0042',
  period: null,
  due_date: '2026-11-05',
  total: eur(12000),
  outstanding: eur(12000),
  rent: null,
  charges: null,
};

const twoReceivables = (changes: Record<string, unknown> = {}) => ({
  data: { ...accountBody.data, leases: [{ ...louisLeaseBody, outstanding: eur(63000), items: 2, receivables: [...louisLeaseBody.receivables, invoice], ...changes }] },
});

async function sheet(body: unknown = twoReceivables(), extra: Record<string, MockRoute> = {}, role: RecoveryRole = 'manager') {
  const view = renderRecovery(<DebtSheetRoute id={DEBT_IDS.louisLease} fallback={null} />, { [`GET ${accountPath}`]: { body }, ...extra }, { search: `locataire=${DEBT_IDS.louis}`, role });
  await screen.findByRole('region', { name: 'Synthèse de l’impayé' });
  return view;
}

const picker = () => screen.getByRole('region', { name: 'Créances à mettre en recouvrement' });
const boxes = () => within(picker()).getAllByRole<HTMLInputElement>('checkbox');

async function confirmOpening() {
  const dialog = await screen.findByRole('dialog');
  await userEvent.click(within(dialog).getByRole('button', { name: 'Ouvrir le dossier' }));
}

describe('ouvrir un dossier en choisissant les créances', () => {
  const routes = { [`POST ${openPath}`]: { status: 201, body: api.openCase } };

  it('coche toutes les créances du bail par défaut et les envoie toutes', async () => {
    const { callsTo, container } = await sheet(twoReceivables(), routes);

    expect(boxes().map((box) => box.checked)).toEqual([true, true]);
    expect(norm(picker().textContent)).toContain('Total sélectionné : 630 €');
    await expectNoA11yViolations(container);
    await userEvent.click(within(picker()).getByRole('button', { name: 'Ouvrir un dossier (2)' }));
    expect(callsTo('POST', openPath)).toHaveLength(0);
    await confirmOpening();

    await waitFor(() => { expect(callsTo('POST', openPath)).toHaveLength(1); });
    expect(callsTo('POST', openPath)[0]?.body).toEqual({
      lease_id: DEBT_IDS.louisLease,
      debtor_party_id: DEBT_IDS.louis,
      installment_ids: [DEBT_IDS.installment],
      invoice_ids: [invoiceId],
    });
  });

  it('n’envoie que les créances restées cochées, aussi depuis « Actions possibles »', async () => {
    const { callsTo } = await sheet(twoReceivables(), routes);

    await userEvent.click(within(picker()).getByRole('checkbox', { name: /FAC-2026-0042/ }));
    expect(norm(picker().textContent)).toContain('Total sélectionné : 510 €');
    await userEvent.click(screen.getByRole('button', { name: 'Ouvrir un dossier, plan d’apurement' }));
    await confirmOpening();

    await waitFor(() => { expect(callsTo('POST', openPath)).toHaveLength(1); });
    expect(callsTo('POST', openPath)[0]?.body).toEqual({ lease_id: DEBT_IDS.louisLease, debtor_party_id: DEBT_IDS.louis, installment_ids: [DEBT_IDS.installment] });
  });

  it('refuse d’ouvrir un dossier sans créance', async () => {
    const { callsTo } = await sheet(twoReceivables(), routes);
    for (const box of boxes()) await userEvent.click(box);

    expect(within(picker()).getByRole('button', { name: 'Ouvrir un dossier (0)' }).hasAttribute('disabled')).toBe(true);
    await userEvent.click(screen.getByRole('button', { name: 'Ouvrir un dossier, mise en demeure' }));
    expect(norm((await screen.findByRole('dialog')).textContent)).toContain('Sélectionnez au moins une créance.');
    expect(callsTo('POST', openPath)).toHaveLength(0);
  });

  it('permet un nouveau dossier quand le précédent est clos', async () => {
    await sheet(twoReceivables({ case: { id: DEBT_IDS.case, number: 'RC-2026-0001', status: 'closed', closed_on: '2026-10-01', procedure: false } }));

    expect(boxes()).toHaveLength(2);
  });

  it.each([
    ['un dossier est déjà ouvert', { case: { id: DEBT_IDS.case, number: 'RC-2026-0001', status: 'open', closed_on: null, procedure: false } }, 'manager'],
    ['le rôle est en lecture seule', {}, 'accountant'],
  ] as const)('ne propose pas de choisir les créances quand %s', async (_label, changes, role) => {
    await sheet(twoReceivables(changes), {}, role);

    expect(screen.queryByRole('region', { name: 'Créances à mettre en recouvrement' })).toBeNull();
    expect(screen.queryByRole('button', { name: /Ouvrir un dossier/ })).toBeNull();
  });
});

describe('synthèse des débiteurs et vue par créance', () => {
  const routes = () => ({ [`GET ${recoveryUrl('/debts')}`]: { body: debtsBody }, ...unpaidRoutes() });

  it('est accessible depuis la liste des dettes', async () => {
    renderRecovery(<DebtsRoute />, routes());

    expect((await screen.findByRole('link', { name: 'Créances et débiteurs' })).getAttribute('href')).toBe('/finances/impayes?vue=creances');
  });

  it('montre les dettes par locataire et les créances à sélectionner', async () => {
    const { callsTo } = renderRecovery(<DebtsRoute />, routes(), { search: 'vue=creances' });

    expect(await screen.findByRole('table', { name: 'Dette échue de chaque locataire' })).toBeTruthy();
    const receivables = await screen.findByRole('table', { name: 'Créances impayées' });
    expect(within(receivables).getAllByRole('checkbox').length).toBeGreaterThan(0);
    expect(screen.getByRole('button', { name: 'Ouvrir un dossier' }).hasAttribute('disabled')).toBe(true);
    expect(screen.getByRole('link', { name: 'Impayés' }).getAttribute('href')).toBe('/finances/impayes');
    expect(callsTo('GET', recoveryUrl('/debts'))).toHaveLength(0);
  });
});
