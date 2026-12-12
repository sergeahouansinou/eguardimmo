import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../../test/axe';
import { createApiBiensSource } from '../../api/apiSource';
import * as api from '../../api/responses.fixtures';
import { org, readRoutes } from '../../api/support';
import { mockApi } from '../../api/testing';
import type { MockRoute } from '../../api/testing';
import { createDemoBiensSource } from '../../demo/store';
import { renderBiens } from '../../testing/harness';
import { ImmeubleOverview } from '../immeubles/ImmeubleOverview';
import { LotOverview } from './LotOverview';

const unitUrl = org(`/units/${api.IDS.unit}`);
const photosUrl = `${unitUrl}/photos`;
const secondUrl = `${photosUrl}/${api.unitPhotoSecond.id}`;
const FILE_BASE = `https://api.test/api/v1/org/${api.IDS.org}/units/${api.IDS.unit}/photos`;

function renderLot(extra: Record<string, MockRoute> = {}) {
  const mock = mockApi({
    ...readRoutes(),
    [`GET ${org('/leases')}`]: { body: api.pageOf('/leases', []) },
    [`GET ${unitUrl}/ownerships`]: { body: { data: [api.ownership] } },
    ...extra,
  });
  const source = createApiBiensSource({ client: mock.client, organizationId: api.IDS.org });
  return { ...renderBiens(<LotOverview id={api.IDS.unit} />, { source, pathname: `/biens/${api.IDS.unit}` }), ...mock };
}

const picture = (name: string, type = 'image/jpeg'): File => new File(['x'], name, { type });

async function openAdding() {
  await userEvent.click(await screen.findByRole('button', { name: 'Ajouter des photos' }));
  return screen.findByRole('dialog');
}

describe('photos réelles d’un lot', () => {
  it('affiche les vignettes servies par le serveur avec les cookies de session, couverture en tête', async () => {
    const { container } = renderLot();
    const cover = await screen.findByRole('img', { name: 'Salon' });
    expect(cover.getAttribute('src')).toBe(`${FILE_BASE}/${api.unitPhotoCover.id}/file`);
    expect(cover.getAttribute('crossorigin')).toBe('use-credentials');
    const second = screen.getByRole('img', { name: 'Photo 1' });
    expect(second.getAttribute('src')).toBe(`${FILE_BASE}/${api.unitPhotoSecond.id}/file`);
    expect(second.getAttribute('crossorigin')).toBe('use-credentials');
    expect(screen.getByText('Photos 2')).toBeTruthy();
    expect(screen.getByText('Couverture · Salon')).toBeTruthy();
    expect(screen.getAllByRole('img')[0]).toBe(cover);
    await expectNoA11yViolations(container);
  });

  it('téléverse les vrais fichiers dans le champ photo puis recharge la fiche et la liste', async () => {
    const { callsTo } = renderLot({ [`POST ${photosUrl}`]: { status: 201, body: api.detail(api.unitPhotoSecond) } });
    const dialog = await openAdding();
    expect(within(dialog).getByText('JPEG, PNG ou WebP, 8 Mo au maximum')).toBeTruthy();
    await userEvent.upload(within(dialog).getByLabelText('Déposer les photos ici'), [picture('salon.jpg'), picture('cuisine.webp', 'image/webp')]);
    await userEvent.click(within(dialog).getByRole('button', { name: 'Ajouter' }));
    expect(await screen.findByText('2 photos ajoutées')).toBeTruthy();
    const posts = callsTo('POST', photosUrl);
    expect(posts.map((call) => (call.form?.get('photo') as File).name)).toEqual(['salon.jpg', 'cuisine.webp']);
    await waitFor(() => { expect(callsTo('GET', photosUrl).length).toBeGreaterThan(1); });
    await waitFor(() => { expect(screen.queryByRole('dialog')).toBeNull(); });
  });

  it('refuse côté poste un fichier de plus de 8 Mo sans rien envoyer', async () => {
    const { callsTo } = renderLot();
    const dialog = await openAdding();
    const heavy = picture('lourde.jpg');
    Object.defineProperty(heavy, 'size', { value: 8 * 1024 * 1024 + 1 });
    await userEvent.upload(within(dialog).getByLabelText('Déposer les photos ici'), heavy);
    expect(await within(dialog).findByText(/« lourde\.jpg » : .*8 Mo au maximum\./)).toBeTruthy();
    expect(within(dialog).getByRole('button', { name: 'Ajouter' }).hasAttribute('disabled')).toBe(true);
    expect(callsTo('POST', photosUrl)).toHaveLength(0);
  });

  it('affiche en français, dans la fenêtre, le refus de format du serveur et garde la fenêtre ouverte', async () => {
    renderLot({ [`POST ${photosUrl}`]: { status: 422, body: api.problem(422, 'unit_photo_invalid', 'Photo refusée', 'Seules les images JPEG, PNG et WebP sont acceptées.') } });
    const dialog = await openAdding();
    await userEvent.upload(within(dialog).getByLabelText('Déposer les photos ici'), picture('plan.png', 'image/png'));
    await userEvent.click(within(dialog).getByRole('button', { name: 'Ajouter' }));
    const alert = await within(dialog).findByRole('alert');
    expect(alert.textContent).toContain('« plan.png » : format refusé, seules les images JPEG, PNG et WebP sont acceptées.');
    expect(screen.getByRole('dialog')).toBeTruthy();
    expect(within(dialog).getByText('plan.png')).toBeTruthy();
    await expectNoA11yViolations(dialog);
  });

  it('affiche la limite de 12 photos du lot', async () => {
    renderLot({ [`POST ${photosUrl}`]: { status: 422, body: api.problem(422, 'unit_photos_limit', 'Trop de photos', 'Un lot compte au plus 12 photos.') } });
    const dialog = await openAdding();
    await userEvent.upload(within(dialog).getByLabelText('Déposer les photos ici'), picture('treizieme.jpg'));
    await userEvent.click(within(dialog).getByRole('button', { name: 'Ajouter' }));
    expect((await within(dialog).findByRole('alert')).textContent).toContain('Limite atteinte : un lot compte au plus 12 photos. « treizieme.jpg » n’a pas été ajoutée.');
  });

  it('recharge la fiche après un échec partiel pour montrer les photos déjà ajoutées', async () => {
    let received = 0;
    const route: MockRoute = () => {
      received += 1;
      return received === 1
        ? { status: 201, body: api.detail(api.unitPhotoSecond) }
        : { status: 422, body: api.problem(422, 'unit_photos_limit', 'Trop de photos', 'Un lot compte au plus 12 photos.') };
    };
    const { callsTo } = renderLot({ [`POST ${photosUrl}`]: route });
    const dialog = await openAdding();
    await userEvent.upload(within(dialog).getByLabelText('Déposer les photos ici'), [picture('a.jpg'), picture('b.jpg')]);
    const before = callsTo('GET', unitUrl).length;
    await userEvent.click(within(dialog).getByRole('button', { name: 'Ajouter' }));
    expect((await within(dialog).findByRole('alert')).textContent).toContain('1 photo ajoutée sur 2.');
    await waitFor(() => { expect(callsTo('GET', unitUrl).length).toBeGreaterThan(before); });
  });

  it('définit une photo comme couverture, sans proposer l’action sur la couverture actuelle', async () => {
    const { callsTo } = renderLot({ [`PATCH ${secondUrl}`]: { body: api.detail({ ...api.unitPhotoSecond, is_cover: true }) } });
    await userEvent.click(await screen.findByRole('button', { name: 'Voir la galerie' }));
    const gallery = await screen.findByRole('dialog', { name: 'Galerie' });
    expect(within(gallery).queryByRole('button', { name: 'Définir comme couverture : Salon' })).toBeNull();
    expect(within(gallery).getByRole('button', { name: 'Supprimer : Salon' })).toBeTruthy();
    await expectNoA11yViolations(gallery);
    await userEvent.click(within(gallery).getByRole('button', { name: 'Définir comme couverture : Photo 1' }));
    await waitFor(() => { expect(callsTo('PATCH', secondUrl)).toHaveLength(1); });
    expect(callsTo('PATCH', secondUrl)[0]?.body).toEqual({ is_cover: true });
    expect(await screen.findByText('Photo de couverture définie')).toBeTruthy();
    await waitFor(() => { expect(callsTo('GET', photosUrl).length).toBeGreaterThan(1); });
  });

  it('ne supprime une photo qu’après confirmation, puis recharge', async () => {
    const { callsTo } = renderLot({ [`DELETE ${secondUrl}`]: { status: 204 } });
    await userEvent.click(await screen.findByRole('button', { name: 'Voir la galerie' }));
    const gallery = await screen.findByRole('dialog', { name: 'Galerie' });
    await userEvent.click(within(gallery).getByRole('button', { name: 'Supprimer : Photo 1' }));
    const confirm = await screen.findByRole('dialog', { name: 'Supprimer cette photo ?' });
    expect(callsTo('DELETE', secondUrl)).toHaveLength(0);
    await userEvent.click(within(confirm).getByRole('button', { name: 'Annuler' }));
    expect(callsTo('DELETE', secondUrl)).toHaveLength(0);
    await userEvent.click(within(gallery).getByRole('button', { name: 'Supprimer : Photo 1' }));
    await userEvent.click(within(await screen.findByRole('dialog', { name: 'Supprimer cette photo ?' })).getByRole('button', { name: 'Supprimer' }));
    await waitFor(() => { expect(callsTo('DELETE', secondUrl)).toHaveLength(1); });
    expect(await screen.findByText('Photo supprimée')).toBeTruthy();
    await waitFor(() => { expect(callsTo('GET', photosUrl).length).toBeGreaterThan(1); });
  });

  it('montre dans la galerie l’échec d’une suppression au lieu de l’avaler', async () => {
    renderLot({ [`DELETE ${secondUrl}`]: { status: 404, body: api.problem(404, 'unit_photo_not_found', 'Photo introuvable', 'Cette photo n’existe pas pour ce lot.') } });
    await userEvent.click(await screen.findByRole('button', { name: 'Voir la galerie' }));
    const gallery = await screen.findByRole('dialog', { name: 'Galerie' });
    await userEvent.click(within(gallery).getByRole('button', { name: 'Supprimer : Photo 1' }));
    await userEvent.click(within(await screen.findByRole('dialog', { name: 'Supprimer cette photo ?' })).getByRole('button', { name: 'Supprimer' }));
    expect((await within(gallery).findByRole('alert')).textContent).toContain('Cette photo n’existe pas pour ce lot.');
  });
});

describe('photos en mode démo et autres propriétaires', () => {
  it('permet en démo d’ajouter, de passer en couverture et de supprimer une photo', async () => {
    const source = createDemoBiensSource({ latencyMs: 0 });
    renderBiens(<LotOverview id="studio-b3" />, { source, pathname: '/biens/studio-b3' });
    const dialog = await openAdding();
    await userEvent.upload(within(dialog).getByLabelText('Déposer les photos ici'), picture('terrasse.jpg'));
    await userEvent.click(within(dialog).getByRole('button', { name: 'Ajouter' }));
    expect(await screen.findByText('Photo ajoutée')).toBeTruthy();
    await userEvent.click(screen.getByRole('button', { name: 'Voir la galerie' }));
    const gallery = await screen.findByRole('dialog', { name: 'Galerie' });
    await userEvent.click(await within(gallery).findByRole('button', { name: 'Définir comme couverture : terrasse.jpg' }));
    expect(await screen.findByText('Photo de couverture définie')).toBeTruthy();
    await waitFor(() => { expect(within(gallery).queryByRole('button', { name: 'Définir comme couverture : terrasse.jpg' })).toBeNull(); });
    await userEvent.click(within(gallery).getByRole('button', { name: 'Supprimer : terrasse.jpg' }));
    await userEvent.click(within(await screen.findByRole('dialog', { name: 'Supprimer cette photo ?' })).getByRole('button', { name: 'Supprimer' }));
    expect(await screen.findByText('Photo supprimée')).toBeTruthy();
    await waitFor(() => { expect(within(gallery).queryByText(/terrasse\.jpg/)).toBeNull(); });
  });

  it('refuse en démo une 13e photo comme le serveur, sans l’ajouter', async () => {
    const source = createDemoBiensSource({ latencyMs: 0 });
    renderBiens(<LotOverview id="apt-a1" />, { source, pathname: '/biens/apt-a1' });
    const dialog = await openAdding();
    await userEvent.upload(within(dialog).getByLabelText('Déposer les photos ici'), picture('treizieme.jpg'));
    await userEvent.click(within(dialog).getByRole('button', { name: 'Ajouter' }));
    expect((await within(dialog).findByRole('alert')).textContent).toContain('Limite atteinte : un lot compte au plus 12 photos. « treizieme.jpg » n’a pas été ajoutée.');
    expect(screen.getByText('Photos 12')).toBeTruthy();
  });

  it('ne propose ni couverture ni suppression sur les photos d’un immeuble', async () => {
    renderBiens(<ImmeubleOverview id="les-tilleuls" />, { pathname: '/biens/immeubles/les-tilleuls' });
    await userEvent.click(await screen.findByRole('button', { name: 'Voir la galerie' }));
    const gallery = await screen.findByRole('dialog', { name: 'Galerie' });
    expect(within(gallery).queryByRole('button', { name: /Supprimer|couverture/ })).toBeNull();
  });
});
