import { PHOTO_MAX_BYTES, PHOTO_MAX_PER_LOT } from '../schemas/common';
import { plural } from './text';

export const PHOTO_MAX_MEGABYTES = PHOTO_MAX_BYTES / (1024 * 1024);

export const photoFormatMessage = (name: string): string => `« ${name} » : format refusé, seules les images JPEG, PNG et WebP sont acceptées.`;
export const photoSizeMessage = (name: string): string => `« ${name} » : fichier trop lourd, ${String(PHOTO_MAX_MEGABYTES)} Mo au maximum.`;
export const photoLimitMessage = (name: string): string => `Limite atteinte : un lot compte au plus ${String(PHOTO_MAX_PER_LOT)} photos. « ${name} » n’a pas été ajoutée.`;
export const photoFieldMessage = (name: string): string => `« ${name} » : fichier refusé, ${String(PHOTO_MAX_MEGABYTES)} Mo au maximum au format JPEG, PNG ou WebP.`;

export const photoProgress = (done: number, total: number): string => (done > 0 ? `${plural(done, 'photo ajoutée', 'photos ajoutées')} sur ${String(total)}. ` : '');

export const NO_PHOTO_MESSAGE = 'Choisissez au moins une photo à ajouter.';
