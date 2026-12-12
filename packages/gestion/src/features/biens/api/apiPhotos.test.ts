import { describe, expect, it } from 'vitest';
import * as api from './responses.fixtures';
import { org, readRoutes, setup } from './support';
import type { MockRoute } from './testing';

const photosUrl = org(`/units/${api.IDS.unit}/photos`);
const photoUrl = org(`/units/${api.IDS.unit}/photos/${api.unitPhotoSecond.id}`);

const picture = (name: string, type = 'image/jpeg'): File => new File(['x'], name, { type });

const refusal = (status: number, code: string, detail: string, extensions: Record<string, unknown> = {}) => ({ status, body: api.problem(status, code, 'Photo refusée', detail, extensions) });

describe('ajout de photos à un lot', () => {
  it('envoie un POST multipart par fichier, dans l’ordre, avec le champ photo', async () => {
    const { source, callsTo } = setup({ [`POST ${photosUrl}`]: { status: 201, body: api.detail(api.unitPhotoSecond) } });
    await source.addLotPhotos(api.IDS.unit, [picture('salon.jpg'), picture('cuisine.png', 'image/png')]);
    const posts = callsTo('POST', photosUrl);
    expect(posts).toHaveLength(2);
    expect(posts.map((call) => (call.form?.get('photo') as File).name)).toEqual(['salon.jpg', 'cuisine.png']);
    expect((posts[1]?.form?.get('photo') as File).type).toBe('image/png');
    expect(posts[0]?.body).toBeNull();
  });

  it('s’arrête au premier refus de format et dit combien de photos sont déjà ajoutées', async () => {
    let received = 0;
    const route: MockRoute = () => {
      received += 1;
      return received === 2 ? refusal(422, 'unit_photo_invalid', 'Seules les images JPEG, PNG et WebP sont acceptées.') : { status: 201, body: api.detail(api.unitPhotoSecond) };
    };
    const { source, callsTo } = setup({ [`POST ${photosUrl}`]: route });
    const error = await source.addLotPhotos(api.IDS.unit, [picture('a.jpg'), picture('b.gif', 'image/gif'), picture('c.jpg')]).catch((reason: unknown) => reason);
    expect(error).toMatchObject({
      kind: 'invalid',
      status: 422,
      code: 'unit_photo_invalid',
      partial: true,
      message: '1 photo ajoutée sur 3. « b.gif » : format refusé, seules les images JPEG, PNG et WebP sont acceptées.',
    });
    expect(callsTo('POST', photosUrl)).toHaveLength(2);
  });

  it('explique la limite de 12 photos sans marquer l’échec comme partiel quand rien n’est ajouté', async () => {
    const { source } = setup({ [`POST ${photosUrl}`]: refusal(422, 'unit_photos_limit', 'Un lot compte au plus 12 photos.') });
    await expect(source.addLotPhotos(api.IDS.unit, [picture('trop.jpg')])).rejects.toMatchObject({
      kind: 'invalid',
      code: 'unit_photos_limit',
      partial: false,
      message: 'Limite atteinte : un lot compte au plus 12 photos. « trop.jpg » n’a pas été ajoutée.',
    });
  });

  it('traduit un fichier trop lourd, refusé par la validation (422) ou par le serveur web (413)', async () => {
    const validation = setup({ [`POST ${photosUrl}`]: refusal(422, 'validation_failed', 'Invalide', { errors: { photo: ['Le fichier est trop volumineux.'] } }) });
    await expect(validation.source.addLotPhotos(api.IDS.unit, [picture('gros.jpg')])).rejects.toMatchObject({
      message: '« gros.jpg » : fichier refusé, 8 Mo au maximum au format JPEG, PNG ou WebP.',
    });
    const web = setup({ [`POST ${photosUrl}`]: refusal(413, 'http_413', 'Trop gros') });
    await expect(web.source.addLotPhotos(api.IDS.unit, [picture('gros.jpg')])).rejects.toMatchObject({ kind: 'invalid', message: '« gros.jpg » : fichier trop lourd, 8 Mo au maximum.' });
  });

  it('laisse remonter telle quelle une erreur imprévue sur la première photo', async () => {
    const { source } = setup({ [`POST ${photosUrl}`]: refusal(403, 'unauthorized', 'Interdit', {}) });
    await expect(source.addLotPhotos(api.IDS.unit, [picture('a.jpg')])).rejects.toMatchObject({ kind: 'forbidden', partial: false });
  });

  it('ne dit pas « refusée » quand la panne survient après des photos acceptées', async () => {
    let received = 0;
    const route: MockRoute = () => {
      received += 1;
      return received === 1 ? { status: 201, body: api.detail(api.unitPhotoSecond) } : { status: 500, body: api.problem(500, 'server_error', 'Erreur', 'Erreur.') };
    };
    const { source } = setup({ [`POST ${photosUrl}`]: route });
    await expect(source.addLotPhotos(api.IDS.unit, [picture('a.jpg'), picture('b.jpg')])).rejects.toMatchObject({
      kind: 'unexpected_response',
      partial: true,
      message: '1 photo ajoutée sur 2. Une erreur est survenue. Réessayez dans un instant.',
    });
  });

  it('refuse une liste vide et un identifiant de lot invalide sans appel réseau', async () => {
    const { source, calls } = setup({});
    await expect(source.addLotPhotos(api.IDS.unit, [])).rejects.toMatchObject({ kind: 'invalid', message: 'Choisissez au moins une photo à ajouter.' });
    await expect(source.addLotPhotos('apt-a1', [picture('a.jpg')])).rejects.toMatchObject({ kind: 'not_found' });
    expect(calls).toHaveLength(0);
  });
});

describe('couverture et suppression d’une photo', () => {
  it('met une photo en couverture par un PATCH is_cover', async () => {
    const { source, callsTo } = setup({ [`PATCH ${photoUrl}`]: { body: api.detail({ ...api.unitPhotoSecond, is_cover: true }) } });
    await source.setLotPhotoCover(api.IDS.unit, api.unitPhotoSecond.id);
    expect(callsTo('PATCH', photoUrl)).toHaveLength(1);
    expect(callsTo('PATCH', photoUrl)[0]?.body).toEqual({ is_cover: true });
  });

  it('supprime une photo par un DELETE et accepte le 204 sans contenu', async () => {
    const { source, callsTo } = setup({ [`DELETE ${photoUrl}`]: { status: 204 } });
    await source.deleteLotPhoto(api.IDS.unit, api.unitPhotoSecond.id);
    expect(callsTo('DELETE', photoUrl)).toHaveLength(1);
  });

  it('remonte un 404 de photo comme introuvable', async () => {
    const { source } = setup({ [`DELETE ${photoUrl}`]: { status: 404, body: api.problem(404, 'unit_photo_not_found', 'Photo introuvable', 'Cette photo n’existe pas pour ce lot.') } });
    await expect(source.deleteLotPhoto(api.IDS.unit, api.unitPhotoSecond.id)).rejects.toMatchObject({ kind: 'not_found', message: 'Cette photo n’existe pas pour ce lot.' });
  });

  it('refuse un identifiant de photo qui n’est pas un UUID, sans appel réseau', async () => {
    const { source, calls } = setup({});
    await expect(source.setLotPhotoCover(api.IDS.unit, 'photo-1')).rejects.toMatchObject({ kind: 'invalid' });
    await expect(source.deleteLotPhoto(api.IDS.unit, 'photo-1')).rejects.toMatchObject({ kind: 'invalid' });
    expect(calls).toHaveLength(0);
  });

  it('relit les photos à chaque lecture du détail du lot', async () => {
    const { source, callsTo } = setup(readRoutes());
    await source.lot(api.IDS.unit);
    await source.lot(api.IDS.unit);
    expect(callsTo('GET', photosUrl)).toHaveLength(2);
  });
});
