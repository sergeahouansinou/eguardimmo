'use client';

import { Button, Icon, cx, useToast } from '@eguardimmo/ui';
import { Camera } from 'lucide-react';
import { useState } from 'react';
import { PhotoAddDialog, PhotoGalleryDialog } from '../components/PhotoDialogs';
import { ErrorPanel } from '../components/QueryState';
import { plural } from '../lib/text';
import { PHOTO_ACCEPT } from '../schemas/common';
import { usePhotoActions, useUnitPhotos } from './hooks';
import { Thumb } from './Thumb';

const SLOTS = [0, 1, 2, 3, 4] as const;

export function PhotoMosaic({ unitId }: { unitId: string }) {
  const query = useUnitPhotos(unitId);
  const actions = usePhotoActions(unitId);
  const toast = useToast();
  const [gallery, setGallery] = useState(false);
  const [adding, setAdding] = useState(false);
  if (query.isError) return <ErrorPanel title="Les photos n’ont pas pu être chargées" onRetry={query.refetch} />;
  const photos = query.data ?? [];
  const hidden = Math.max(0, photos.length - SLOTS.length);

  return (
    <section aria-label="Photos du bien" className="grid grid-cols-2 grid-rows-[180px_90px_90px] gap-2 sm:grid-cols-[2fr_1fr_1fr] sm:grid-rows-[150px_150px]">
      {SLOTS.map((slot) => {
        const photo = photos[slot];
        return (
          <div key={slot} className={cx('relative min-h-0 overflow-hidden rounded-[10px]', slot === 0 && 'col-span-2 sm:col-span-1 sm:row-span-2')}>
            {photo ? (
              <button type="button" aria-label={`Voir la photo : ${photo.label}`} onClick={() => { setGallery(true); }} className="block size-full focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-focus">
                <Thumb url={photo.url ?? null} alt={photo.label} className="size-full" />
              </button>
            ) : (
              <Thumb url={null} className="size-full" />
            )}
            {slot === SLOTS.length - 1 && query.data ? (
              <Button variant="secondary" size="sm" onClick={() => { setAdding(true); }} className="absolute right-2.5 bottom-2.5 max-w-[calc(100%-1.25rem)]">
                <Icon icon={Camera} />
                {hidden > 0 ? `+${plural(hidden, 'photo')} · Ajouter` : 'Ajouter'}
              </Button>
            ) : null}
          </div>
        );
      })}
      <PhotoGalleryDialog
        open={gallery}
        onOpenChange={setGallery}
        photos={photos}
        count={photos.length}
        onSetCover={async (photoId) => {
          await actions.setCover.mutateAsync(photoId);
          toast.show({ tone: 'success', title: 'Photo de couverture définie' });
        }}
        onDelete={async (photoId) => {
          await actions.remove.mutateAsync(photoId);
          toast.show({ tone: 'success', title: 'Photo supprimée' });
        }}
      />
      <PhotoAddDialog
        open={adding}
        onOpenChange={setAdding}
        accept={PHOTO_ACCEPT}
        pending={actions.add.isPending}
        onAdd={async (files) => {
          await actions.add.mutateAsync(files);
          toast.show({ tone: 'success', title: files.length > 1 ? `${String(files.length)} photos ajoutées` : 'Photo ajoutée' });
        }}
      />
    </section>
  );
}
