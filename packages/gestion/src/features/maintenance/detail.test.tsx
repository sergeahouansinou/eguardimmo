import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import * as quotes from './api/quotes.fixtures';
import * as api from './api/responses.fixtures';
import { InterventionDetailPage } from './InterventionDetailPage';
import { maintenanceUrl, renderMaintenance } from './testing';
import type { MockRoute } from './api/testing';

const at = (path = '') => maintenanceUrl(`/interventions/${api.IDS.intervention}${path}`);
const show = (body: unknown): Record<string, MockRoute> => ({ [`GET ${at()}`]: { body } });
const menuButton = () => screen.findByRole('button', { name: 'Actions sur l’intervention' });

async function choose(user: ReturnType<typeof userEvent.setup>, name: string) {
  await user.click(await menuButton());
  await user.click(await screen.findByRole('menuitem', { name }));
}

describe('fiche d’une intervention signalée', () => {
  it('affiche synthèse, pièces, journal et actions du rôle propriétaire', async () => {
    const { container } = renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.reportedDetail));

    expect(await screen.findByRole('heading', { level: 1, name: api.LABELS.title })).toBeTruthy();
    expect(screen.getAllByText('INT-2026-0001').length).toBeGreaterThan(0);
    expect(screen.getAllByText('Signalée').length).toBeGreaterThan(0);
    expect(screen.getByText(api.LABELS.property, { exact: false })).toBeTruthy();
    expect(screen.getByText('Photo avant travaux')).toBeTruthy();
    expect(screen.getByText('Intervention signalée')).toBeTruthy();
    await user_openMenu();
    expect(screen.getByRole('menuitem', { name: 'Qualifier' })).toBeTruthy();
    expect(screen.getByRole('menuitem', { name: 'Classer sans suite' })).toBeTruthy();
    expect(screen.queryByRole('menuitem', { name: 'Clôturer' })).toBeNull();
    await expectNoA11yViolations(container);
  });

  it('qualifie avec la version lue et les montants en unités mineures', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, { ...show(api.reportedDetail), [`POST ${at('/qualify')}`]: { body: api.ack(api.IDS.intervention) } });
    await choose(user, 'Qualifier');
    const dialog = await screen.findByRole('dialog', { name: 'Qualifier l’intervention' });

    await user.type(within(dialog).getByLabelText('Estimation hors engagement'), '420,50');
    await user.click(within(dialog).getByRole('button', { name: 'Qualifier' }));

    await waitFor(() => { expect(callsTo('POST', at('/qualify'))).toHaveLength(1); });
    expect(callsTo('POST', at('/qualify'))[0]?.body).toMatchObject({ lock_version: 1, priority: 'normal', estimated_amount: 42050, nature_term_id: api.IDS.nature });
  });

  it('recharge et prévient quand la version a changé (409)', async () => {
    const user = userEvent.setup();
    let reads = 0;
    const { callsTo } = renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, {
      [`GET ${at()}`]: () => { reads += 1; return { body: api.reportedDetail }; },
      [`POST ${at('/qualify')}`]: { status: 409, body: api.problemBody(409, 'intervention_stale_version', 'Stale') },
    });
    await choose(user, 'Qualifier');
    const dialog = await screen.findByRole('dialog', { name: 'Qualifier l’intervention' });
    await user.click(within(dialog).getByRole('button', { name: 'Qualifier' }));

    expect(await screen.findByText('Intervention modifiée entre-temps')).toBeTruthy();
    await waitFor(() => { expect(reads).toBeGreaterThan(1); });
    expect(callsTo('POST', at('/qualify'))).toHaveLength(1);
    expect(screen.queryByRole('dialog', { name: 'Qualifier l’intervention' })).toBeNull();
  });

  it('classe sans suite avec motif et explication', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, { ...show(api.reportedDetail), [`POST ${at('/decline')}`]: { body: api.ack(api.IDS.intervention) } });
    await choose(user, 'Classer sans suite');
    const dialog = await screen.findByRole('dialog', { name: 'Classer sans suite' });

    await user.click(within(dialog).getByRole('button', { name: 'Classer sans suite' }));
    expect(await within(dialog).findByText('La note doit contenir entre 3 et 500 caractères.')).toBeTruthy();
    expect(callsTo('POST', at('/decline'))).toHaveLength(0);

    await user.type(within(dialog).getByLabelText(/Explication/), 'Doublon du 10 novembre');
    await user.click(within(dialog).getByRole('button', { name: 'Classer sans suite' }));
    await waitFor(() => { expect(callsTo('POST', at('/decline'))).toHaveLength(1); });
    expect(callsTo('POST', at('/decline'))[0]?.body).toEqual({ lock_version: 1, reason: 'other', note: 'Doublon du 10 novembre' });
  });

  it('annule après confirmation', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, { ...show(api.reportedDetail), [`POST ${at('/cancel')}`]: { body: api.ack(api.IDS.intervention) } });
    await choose(user, 'Annuler l’intervention');
    await user.click(await screen.findByRole('button', { name: 'Annuler l’intervention' }));
    await waitFor(() => { expect(callsTo('POST', at('/cancel'))).toHaveLength(1); });
    expect(callsTo('POST', at('/cancel'))[0]?.body).toEqual({ lock_version: 1 });
  });

  it('affiche un message clair quand l’intervention est introuvable', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, { [`GET ${at()}`]: { status: 404, body: api.problemBody(404, 'intervention_not_found', 'x') } });
    expect(await screen.findByText('Intervention introuvable')).toBeTruthy();
  });

  it('ajoute un commentaire avec ses visibilités', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, { ...show(api.reportedDetail), [`POST ${at('/comments')}`]: { status: 201, body: api.ack(api.IDS.event) } });
    await user.type(await screen.findByLabelText('Nouveau commentaire'), 'Le plombier passe jeudi');
    await user.click(screen.getByRole('checkbox', { name: 'Visible par le locataire' }));
    await user.click(screen.getByRole('button', { name: 'Commenter' }));
    await waitFor(() => { expect(callsTo('POST', at('/comments'))).toHaveLength(1); });
    expect(callsTo('POST', at('/comments'))[0]?.body).toEqual({ text: 'Le plombier passe jeudi', visible_to_tenant: true, visible_to_owner: false });
  });
});

async function user_openMenu() {
  await userEvent.click(await menuButton());
}

describe('rôles', () => {
  it('un comptable ne voit aucune action sur le cycle de vie ni sur les commentaires', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.reportedDetail), { role: 'accountant' });
    expect(await screen.findByRole('heading', { level: 1, name: api.LABELS.title })).toBeTruthy();
    expect(screen.queryByRole('button', { name: 'Actions sur l’intervention' })).toBeNull();
    expect(screen.queryByLabelText('Nouveau commentaire')).toBeNull();
    expect(screen.queryByRole('button', { name: 'Ajouter une pièce' })).toBeNull();
  });

  it('un responsable gère l’intervention mais ne règle ni n’impute', async () => {
    const user = userEvent.setup();
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.advancedWithInvoiceDetail), { role: 'manager' });
    await screen.findByText(`Facture ${api.LABELS.invoiceNumber}`);
    await user.click(screen.getByRole('button', { name: `Actions pour la facture ${api.LABELS.invoiceNumber}` }));
    expect(screen.queryByRole('menuitem', { name: 'Imputer la facture' })).toBeNull();
    expect(screen.queryByRole('menuitem', { name: 'Enregistrer un règlement' })).toBeNull();
    expect(screen.getByRole('menuitem', { name: 'Annuler la facture' })).toBeTruthy();
  });

  it('un comptable impute et règle mais ne modifie pas les devis ni l’accord', async () => {
    const user = userEvent.setup();
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.advancedWithInvoiceDetail), { role: 'accountant' });
    await screen.findByText(`Facture ${api.LABELS.invoiceNumber}`);
    expect(screen.queryByRole('button', { name: 'Actions pour la demande d’accord' })).toBeNull();
    expect(screen.queryByRole('button', { name: `Actions pour le devis ${api.LABELS.quoteReference}` })).toBeNull();
    await user.click(screen.getByRole('button', { name: `Actions pour la facture ${api.LABELS.invoiceNumber}` }));
    expect(screen.getByRole('menuitem', { name: 'Imputer la facture' })).toBeTruthy();
  });
});

const writeTarget = { partyId: api.IDS.reporter, partyName: api.LABELS.reporter, leases: [{ id: api.reportedDetail.data.lease_id, label: `Bail ${api.reportedDetail.data.unit.reference}` }], defaultLeaseId: api.reportedDetail.data.lease_id };

describe('en-tête de la fiche', () => {
  it('décrit le signalement et le mandant dans le sous-titre', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.advancedDetail));
    expect(await screen.findByText(`INT-2026-0001 · Signalée par ${api.LABELS.reporter} le 18/11/2026 · mandant ${api.LABELS.mandant}`)).toBeTruthy();
  });

  it('confie « Écrire au locataire » à la capacité de l’application avec le bail de l’intervention', async () => {
    const calls: unknown[] = [];
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.reportedDetail), {
      writeToTenant: (target) => { calls.push(target); return <button type="button">Écrire au locataire</button>; },
    });
    expect(await screen.findByRole('button', { name: 'Écrire au locataire' })).toBeTruthy();
    expect(calls[0]).toEqual(writeTarget);
  });

  it('retombe sur un lien vers le nouveau message sans capacité de l’application', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.reportedDetail));
    expect((await screen.findByRole('link', { name: 'Écrire au locataire' })).getAttribute('href')).toBe(`/messages/nouveau?destinataire=${api.IDS.reporter}`);
  });

  it('n’offre pas d’écrire au locataire sans signalant', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show({ data: { ...api.reportedDetail.data, origin: 'team', reporter: null } }));
    await screen.findByRole('heading', { level: 1, name: api.LABELS.title });
    expect(screen.queryByRole('link', { name: 'Écrire au locataire' })).toBeNull();
  });

  it('soumet l’unique devis reçu depuis l’en-tête', async () => {
    const user = userEvent.setup();
    const { callsTo } = renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, {
      ...show(quotes.detailWithReceivedQuote),
      [`POST ${at(`/quotes/${api.IDS.quote}/submit`)}`]: { body: api.ack(api.IDS.quote) },
    });
    await user.click(await screen.findByRole('button', { name: 'Soumettre le devis' }));
    await waitFor(() => { expect(callsTo('POST', at(`/quotes/${api.IDS.quote}/submit`))).toHaveLength(1); });
    expect((await screen.findAllByText('Devis soumis au mandant')).length).toBeGreaterThan(0);
  });

  it('ne propose pas de soumettre un devis déjà soumis ou à un comptable', async () => {
    const { unmount } = renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.advancedDetail));
    await screen.findByRole('heading', { level: 1, name: api.LABELS.title });
    expect(screen.queryByRole('button', { name: 'Soumettre le devis' })).toBeNull();
    unmount();
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(quotes.detailWithReceivedQuote), { role: 'accountant' });
    await screen.findByRole('heading', { level: 1, name: api.LABELS.title });
    expect(screen.queryByRole('button', { name: 'Soumettre le devis' })).toBeNull();
  });
});

describe('chiffres clés et sections de la fiche', () => {
  it('affiche priorité, échéance, devis reçu et plafond sans accord', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.advancedDetail));
    const ceiling = await screen.findByRole('region', { name: 'Plafond sans accord' });
    expect(within(ceiling).getByText(/^500\s€$/)).toBeTruthy();
    expect(within(ceiling).getByText('accord du mandant requis')).toBeTruthy();
    const quote = screen.getByRole('region', { name: 'Devis reçu' });
    expect(within(quote).getByText(/^720\s€ TTC$/)).toBeTruthy();
    expect(within(quote).getByText('le 17/11/2026')).toBeTruthy();
    expect(screen.getByRole('region', { name: 'Priorité' })).toBeTruthy();
    expect(screen.getByRole('region', { name: 'Échéance' })).toBeTruthy();
  });

  it('n’affiche ni devis ni plafond quand l’intervention n’en porte pas', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.reportedDetail));
    await screen.findByRole('region', { name: 'Priorité' });
    expect(screen.queryByRole('region', { name: 'Devis reçu' })).toBeNull();
    expect(screen.queryByRole('region', { name: 'Plafond sans accord' })).toBeNull();
  });

  it('titre les sections comme la planche', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.advancedDetail));
    await screen.findByRole('heading', { level: 1, name: api.LABELS.title });
    expect(screen.getAllByRole('heading', { level: 2 }).map((heading) => heading.textContent)).toEqual(['Informations', 'Photos et pièces', 'Suivi', 'Devis et accord du mandant', 'Passages', 'Factures du prestataire']);
  });
});

const ledgerValue = (label: string) => screen.getAllByText(label).find((element) => element.tagName === 'SPAN')?.nextSibling?.textContent;

describe('détail d’un devis', () => {
  it('détaille les lignes, les totaux, le destinataire et le délai de réponse', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.advancedDetail));
    const table = await screen.findByRole('table', { name: `Détail du devis ${api.LABELS.quoteReference}` });
    expect(within(table).getAllByRole('columnheader').map((cell) => cell.textContent)).toEqual(['Désignation', 'Quantité', 'Prix unitaire HT', 'TVA', 'Total HT']);
    const [, line] = within(table).getAllByRole('row');
    expect(line?.textContent.replace(/\s/g, ' ')).toMatch(/^Réparation du siphon1 forfait600 €20 %600 €$/);
    expect(ledgerValue('Total HT')).toMatch(/^600\s€$/);
    expect(ledgerValue('TVA')).toMatch(/^120\s€$/);
    expect(ledgerValue('Total TTC')).toMatch(/^720\s€$/);
    expect(screen.getByText('Destinataire').nextSibling?.textContent).toBe(api.LABELS.mandant);
    expect(screen.getByText('Réponse sous').nextSibling?.textContent).toBe('48 h');
  });

  it('alerte quand le devis dépasse le plafond du mandat', async () => {
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(api.advancedDetail));
    const alert = await screen.findByText(/dépassent de 220\s€ le plafond du mandat/);
    expect(alert.textContent).toMatch(/^720\s€ dépassent de 220\s€ le plafond du mandat$/);
    expect(screen.getByText(/fixe à 500\s€ le montant des travaux engageables sans accord/)).toBeTruthy();
  });

  it('n’alerte pas sous le plafond et n’annonce pas de délai sans demande d’accord', async () => {
    const under = { data: { ...quotes.detailWithReceivedQuote.data, ceiling_amount: { amount: 100000, currency: 'EUR' } } };
    renderMaintenance(<InterventionDetailPage id={api.IDS.intervention} />, show(under));
    await screen.findByRole('table', { name: `Détail du devis ${api.LABELS.quoteReference}` });
    expect(screen.queryByText(/dépassent de/)).toBeNull();
    expect(screen.queryByText('Réponse sous')).toBeNull();
    expect(screen.getByText('Destinataire')).toBeTruthy();
  });
});
