import { BiensError } from '../errors';
import { NO_PHOTO_MESSAGE, photoFormatMessage, photoLimitMessage, photoProgress, photoSizeMessage } from '../lib/photos';
import { PHOTO_MAX_BYTES, PHOTO_MAX_PER_LOT } from '../schemas/common';
import { buildLotDetail } from './read-lots';
import type { DemoState } from './state';

const ACCEPTED_TYPES: readonly string[] = ['image/jpeg', 'image/png', 'image/webp'];

function lotDetail(state: DemoState, id: string) {
  const detail = buildLotDetail(state, id);
  if (!detail) throw new BiensError('Bien introuvable.');
  return detail;
}

function refusal(file: File, count: number): string | null {
  if (!ACCEPTED_TYPES.includes(file.type)) return photoFormatMessage(file.name);
  if (file.size > PHOTO_MAX_BYTES) return photoSizeMessage(file.name);
  if (count >= PHOTO_MAX_PER_LOT) return photoLimitMessage(file.name);
  return null;
}

export function addLotPhotos(state: DemoState, id: string, files: File[]): void {
  const record = state.lots.find((item) => item.row.id === id);
  if (!record) throw new BiensError('Bien introuvable.');
  if (files.length === 0) throw new BiensError(NO_PHOTO_MESSAGE);
  let count = lotDetail(state, id).photoCount;
  files.forEach((file, done) => {
    const reason = refusal(file, count);
    if (reason !== null) throw new BiensError(`${photoProgress(done, files.length)}${reason}`, { partial: done > 0 });
    record.photoNames.push(file.name);
    count += 1;
  });
}

export function setLotPhotoCover(state: DemoState, id: string, photoId: string): void {
  const record = state.lots.find((item) => item.row.id === id);
  if (!record) throw new BiensError('Bien introuvable.');
  if (!lotDetail(state, id).photos.some((photo) => photo.id === photoId)) throw new BiensError('Photo introuvable.');
  record.coverPhotoId = photoId;
}

export function deleteLotPhoto(state: DemoState, id: string, photoId: string): void {
  const record = state.lots.find((item) => item.row.id === id);
  if (!record) throw new BiensError('Bien introuvable.');
  if (!lotDetail(state, id).photos.some((photo) => photo.id === photoId)) throw new BiensError('Photo introuvable.');
  record.removedPhotoIds = [...(record.removedPhotoIds ?? []), photoId];
}
