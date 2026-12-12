import { ApiError } from '@eguardimmo/api';
import { z } from 'zod';
import { BiensError } from '../errors';
import { NO_PHOTO_MESSAGE, photoFieldMessage, photoFormatMessage, photoLimitMessage, photoProgress, photoSizeMessage } from '../lib/photos';
import type { Photo } from '../schemas/common';
import { invalid } from './apiErrors';
import type { PhotoUrl } from './apiMapping';
import { requireServerId } from './apiPayloads';
import { unitPath } from './apiReads';
import { apiUnitPhotoResponseSchema, apiUnitPhotosResponseSchema } from './apiSchemas';
import type { ApiUnitPhoto } from './apiSchemas';
import type { Transport } from './apiTransport';

const PHOTO_FIELD = 'photo';

const photosPath = (unitId: string): string => `${unitPath(unitId)}/photos`;
const photoPath = (unitId: string, photoId: string): string => `${photosPath(unitId)}/${encodeURIComponent(requireServerId(photoId, 'Photo'))}`;

export async function fetchUnitPhotos(transport: Transport, unitId: string): Promise<ApiUnitPhoto[]> {
  return (await transport.get(photosPath(unitId), apiUnitPhotosResponseSchema)).data;
}

export function toPhotoTiles(unitId: string, photos: readonly ApiUnitPhoto[], photoUrl: PhotoUrl): Photo[] {
  const tiles = photos.map((photo, index) => ({
    id: photo.id,
    label: photo.caption !== null && photo.caption.trim() !== '' ? photo.caption : `Photo ${String(index + 1)}`,
    cover: photo.is_cover,
    url: photoUrl(unitId, photo.id),
  }));
  return [...tiles.filter((tile) => tile.cover), ...tiles.filter((tile) => !tile.cover)];
}

const isTooLarge = (error: unknown): boolean => error instanceof ApiError && error.status === 413;

function refusal(error: unknown, name: string): string | null {
  if (isTooLarge(error)) return photoSizeMessage(name);
  if (!(error instanceof BiensError)) return null;
  if (error.code === 'unit_photo_invalid') return photoFormatMessage(name);
  if (error.code === 'unit_photos_limit') return photoLimitMessage(name);
  if (error.status === 422 && PHOTO_FIELD in error.fieldErrors) return photoFieldMessage(name);
  return null;
}

function uploadFailure(error: unknown, name: string, done: number, total: number): unknown {
  const reason = refusal(error, name);
  if (done === 0 && reason === null) return error;
  const known = error instanceof BiensError ? error : null;
  return new BiensError(`${photoProgress(done, total)}${reason ?? known?.message ?? 'Une erreur est survenue. Réessayez dans un instant.'}`, {
    kind: known?.kind ?? (isTooLarge(error) ? 'invalid' : 'unexpected_response'),
    status: known?.status ?? undefined,
    code: known?.code,
    fieldErrors: known?.fieldErrors,
    partial: done > 0,
    cause: error,
  });
}

export async function uploadUnitPhotos(transport: Transport, unitId: string, files: readonly File[]): Promise<void> {
  if (files.length === 0) throw invalid(NO_PHOTO_MESSAGE);
  let done = 0;
  for (const file of files) {
    const form = new FormData();
    form.append(PHOTO_FIELD, file, file.name);
    try {
      await transport.post(photosPath(unitId), apiUnitPhotoResponseSchema, form);
    } catch (error) {
      throw uploadFailure(error, file.name, done, files.length);
    }
    done += 1;
  }
}

export async function setUnitPhotoCover(transport: Transport, unitId: string, photoId: string): Promise<void> {
  await transport.patch(photoPath(unitId, photoId), apiUnitPhotoResponseSchema, { is_cover: true });
}

export async function deleteUnitPhoto(transport: Transport, unitId: string, photoId: string): Promise<void> {
  await transport.delete(photoPath(unitId, photoId), z.null());
}
