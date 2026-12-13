import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { LegalIdentityPage } from './LegalIdentityPage';
import { validateLogo } from './LegalLogoSection';
import * as fx from './api/responses.fixtures';
import { legalUrl, orgUrl } from './api/testing';
import { renderLegal } from './testing';

const logoUrl = `${orgUrl}/logo`;
const routes = { [`GET ${orgUrl}`]: { body: fx.organization }, [`GET ${legalUrl}`]: { body: fx.identity } };
const png = (size = 1024) => new File([new Uint8Array(size)], 'logo.png', { type: 'image/png' });

async function section() {
  return within(await screen.findByRole('region', { name: 'Logo' }));
}

describe('logo de l’agence dans les réglages', () => {
  it('montre le logo actuel servi par l’API, sans violation d’accessibilité', async () => {
    const { container } = renderLegal(<LegalIdentityPage />, { ...routes, [`GET ${orgUrl}`]: { body: fx.organizationWithLogo } });

    const logo = (await section()).getByRole('img', { name: 'Logo actuel de Agence du Port SARL' });
    expect(logo.getAttribute('src')).toBe(`https://api.test${fx.organizationWithLogo.data.logo_url}`);
    await expectNoA11yViolations(container);
  });

  it('envoie le fichier choisi au serveur puis confirme', async () => {
    const { fetchImpl, callsTo } = renderLegal(<LegalIdentityPage />, { ...routes, [`POST ${logoUrl}`]: { body: fx.organizationWithLogo } });
    const zone = await section();
    expect(zone.getByText('Aucun logo déposé.')).toBeTruthy();
    expect(zone.getByRole<HTMLButtonElement>('button', { name: 'Enregistrer le logo' }).disabled).toBe(true);

    await userEvent.upload(zone.getByLabelText('Nouveau logo'), png());
    await userEvent.click(zone.getByRole('button', { name: 'Enregistrer le logo' }));

    await waitFor(() => { expect(callsTo('POST', logoUrl)).toHaveLength(1); });
    const envoi = fetchImpl.mock.calls.find(([, init]) => init?.method === 'POST')?.[1]?.body;
    expect(envoi).toBeInstanceOf(FormData);
    expect((envoi as FormData).get('file')).toBeInstanceOf(File);
    expect(await screen.findByText('Logo enregistré')).toBeTruthy();
  });

  it('remplace le logo existant par le fichier choisi', async () => {
    const { callsTo } = renderLegal(<LegalIdentityPage />, { ...routes, [`GET ${orgUrl}`]: { body: fx.organizationWithLogo }, [`POST ${logoUrl}`]: { body: fx.organizationWithLogo } });
    const zone = await section();
    expect(zone.queryByLabelText('Nouveau logo')).toBeNull();

    await userEvent.upload(zone.getByLabelText('Remplacer le logo'), png());
    await userEvent.click(zone.getByRole('button', { name: 'Enregistrer le logo' }));

    await waitFor(() => { expect(callsTo('POST', logoUrl)).toHaveLength(1); });
    expect(await screen.findByText('Logo enregistré')).toBeTruthy();
  });

  it('retire le logo existant', async () => {
    const { callsTo } = renderLegal(<LegalIdentityPage />, { ...routes, [`GET ${orgUrl}`]: { body: fx.organizationWithLogo }, [`DELETE ${logoUrl}`]: { body: fx.organization } });

    await userEvent.click((await section()).getByRole('button', { name: 'Retirer le logo' }));

    await waitFor(() => { expect(callsTo('DELETE', logoUrl)).toHaveLength(1); });
    expect(await screen.findByText('Logo retiré')).toBeTruthy();
  });

  it('affiche le refus du serveur sans le confondre avec un succès', async () => {
    renderLegal(<LegalIdentityPage />, {
      ...routes,
      [`POST ${logoUrl}`]: { status: 422, body: { type: 'about:blank', title: 'Données invalides', status: 422, code: 'validation_failed', detail: 'Le fichier n’est pas une image acceptée.', errors: { file: ['Ce fichier n’est pas une image acceptée.'] } } },
    });
    const zone = await section();

    await userEvent.upload(zone.getByLabelText('Nouveau logo'), png());
    await userEvent.click(zone.getByRole('button', { name: 'Enregistrer le logo' }));

    expect(await zone.findByText('Logo non enregistré')).toBeTruthy();
    expect(screen.queryByText('Logo enregistré')).toBeNull();
  });

  it('laisse un gestionnaire voir le logo sans pouvoir le changer', async () => {
    renderLegal(<LegalIdentityPage />, { ...routes, [`GET ${orgUrl}`]: { body: fx.organizationWithLogo } }, { role: 'manager' });
    const zone = await section();

    expect(zone.getByRole('img')).toBeTruthy();
    expect(zone.queryByLabelText('Remplacer le logo')).toBeNull();
    expect(zone.queryByLabelText('Nouveau logo')).toBeNull();
    expect(zone.queryByRole('button', { name: 'Retirer le logo' })).toBeNull();
  });

  it('refuse côté navigateur un type ou un poids non acceptés', () => {
    expect(validateLogo(png())).toBeNull();
    expect(validateLogo(new File(['x'], 'logo.gif', { type: 'image/gif' }))).toBe('Choisissez une image PNG, JPEG ou WebP.');
    expect(validateLogo(png(2 * 1024 * 1024 + 1))).toBe('Le logo ne doit pas dépasser 2 Mo.');
  });
});
