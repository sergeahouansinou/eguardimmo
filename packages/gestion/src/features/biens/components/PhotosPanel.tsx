'use client';

import { Button } from '@eguardimmo/ui';
import { useState } from 'react';
import { plural } from '../lib/text';
import { PHOTO_ACCEPT } from '../schemas/common';
import { Panel } from './Panels';
import { PhotoAddDialog, PhotoGalleryDialog, Tile } from './PhotoDialogs';
import type { Outcome, PhotoTile } from './PhotoDialogs';

export type { PhotoTile } from './PhotoDialogs';

export interface PhotosPanelProps {
  photos: readonly PhotoTile[];
  count: number;
  pending: boolean;
  onAdd: (files: File[]) => Outcome;
  onSetCover?: (photoId: string) => Outcome;
  onDelete?: (photoId: string) => Outcome;
  accept?: readonly string[];
}

export function PhotosPanel({ photos, count, pending, onAdd, onSetCover, onDelete, accept = PHOTO_ACCEPT }: PhotosPanelProps) {
  const [adding, setAdding] = useState(false);
  const [gallery, setGallery] = useState(false);
  const shown = photos.slice(0, 5);
  const hidden = Math.max(0, count - shown.length);

  return (
    <Panel
      title={`Photos ${String(count)}`}
      action={
        <div className="flex flex-wrap gap-1">
          <Button variant="secondary" size="sm" onClick={() => { setAdding(true); }}>
            Ajouter des photos
          </Button>
          <Button variant="ghost" size="sm" disabled={photos.length === 0} onClick={() => { setGallery(true); }}>
            Voir la galerie
          </Button>
        </div>
      }
    >
      {shown.length === 0 ? (
        <p className="text-body text-fg-muted">Aucune photo pour le moment. Ajoutez des photos pour valoriser le bien.</p>
      ) : (
        <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
          {shown.map((photo, index) => (
            <Tile key={photo.id} photo={photo} className={index === 0 ? 'col-span-2 row-span-2 sm:col-span-2' : undefined} />
          ))}
          {hidden > 0 ? (
            <button type="button" onClick={() => { setGallery(true); }} className="flex min-h-20 items-center justify-center rounded-md bg-muted text-body font-medium text-fg-muted hover:bg-line">
              {`+${plural(hidden, 'photo')}`}
            </button>
          ) : null}
        </div>
      )}
      <PhotoGalleryDialog open={gallery} onOpenChange={setGallery} photos={photos} count={count} {...(onSetCover ? { onSetCover } : {})} {...(onDelete ? { onDelete } : {})} />
      <PhotoAddDialog open={adding} onOpenChange={setAdding} pending={pending} onAdd={onAdd} accept={accept} />
    </Panel>
  );
}
