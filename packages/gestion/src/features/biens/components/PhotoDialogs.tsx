'use client';

import { Alert, Button, ConfirmDialog, Dialog, DialogContent, Icon, IconButton, cx } from '@eguardimmo/ui';
import { Image as ImageIcon, Star, Trash2 } from 'lucide-react';
import { useState } from 'react';
import { errorMessage } from '../hooks/useCommand';
import { PHOTO_MAX_MEGABYTES } from '../lib/photos';
import { plural } from '../lib/text';
import { PHOTO_MAX_BYTES } from '../schemas/common';
import { FilePicker } from './FilePicker';
import type { PickedFile } from './FilePicker';

export interface PhotoTile {
  id: string;
  label: string;
  cover: boolean;
  url?: string | null;
}

export type Outcome = void | Promise<void>;

export function Tile({ photo, className }: { photo: PhotoTile; className?: string }) {
  const caption = photo.cover ? `Couverture · ${photo.label}` : photo.label;
  if (photo.url) {
    return (
      <figure className={cx('flex min-h-20 flex-col overflow-hidden rounded-md bg-muted', className)}>
        <img src={photo.url} alt={photo.label} crossOrigin="use-credentials" loading="lazy" className="aspect-[4/3] w-full flex-1 object-cover" />
        <figcaption className="px-2 py-1 text-center text-caption text-fg-muted">{caption}</figcaption>
      </figure>
    );
  }
  return (
    <figure className={cx('flex min-h-20 flex-col items-center justify-center gap-1 rounded-md bg-muted p-2 text-center', className)}>
      <Icon icon={ImageIcon} size={20} className="text-fg-subtle" />
      <figcaption className="text-caption text-fg-muted">{caption}</figcaption>
    </figure>
  );
}

export interface PhotoGalleryDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  photos: readonly PhotoTile[];
  count: number;
  onSetCover?: (photoId: string) => Outcome;
  onDelete?: (photoId: string) => Outcome;
}

export function PhotoGalleryDialog({ open, onOpenChange, photos, count, onSetCover, onDelete }: PhotoGalleryDialogProps) {
  const [busyId, setBusyId] = useState<string | null>(null);
  const [galleryError, setGalleryError] = useState<string | null>(null);
  const [toDelete, setToDelete] = useState<PhotoTile | null>(null);

  const act = async (photoId: string, run: Outcome) => {
    setGalleryError(null);
    setBusyId(photoId);
    try {
      await run;
      setToDelete(null);
    } catch (error) {
      setGalleryError(errorMessage(error));
      setToDelete(null);
    } finally {
      setBusyId(null);
    }
  };

  return (
    <>
      <Dialog open={open} onOpenChange={(next) => { onOpenChange(next); if (!next) setGalleryError(null); }}>
        <DialogContent title="Galerie" description={plural(count, 'photo')} className="max-h-[85vh]">
          <div className="flex flex-col gap-2 overflow-y-auto p-4">
            {galleryError ? <Alert tone="danger" title="Action impossible">{galleryError}</Alert> : null}
            {photos.length === 0 ? <p className="text-body text-fg-muted">Aucune photo.</p> : null}
            <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
              {photos.map((photo) => (
                <div key={photo.id} className="flex flex-col gap-1">
                  <Tile photo={photo} />
                  {onSetCover || onDelete ? (
                    <div className="flex justify-end gap-1">
                      {onSetCover && !photo.cover ? (
                        <IconButton label={`Définir comme couverture : ${photo.label}`} icon={Star} disabled={busyId !== null} onClick={() => { void act(photo.id, onSetCover(photo.id)); }} />
                      ) : null}
                      {onDelete ? <IconButton label={`Supprimer : ${photo.label}`} icon={Trash2} variant="danger" disabled={busyId !== null} onClick={() => { setToDelete(photo); }} /> : null}
                    </div>
                  ) : null}
                </div>
              ))}
            </div>
          </div>
        </DialogContent>
      </Dialog>
      {onDelete ? (
        <ConfirmDialog
          open={toDelete !== null}
          onOpenChange={(next) => { if (!next) setToDelete(null); }}
          title="Supprimer cette photo ?"
          description={toDelete ? `« ${toDelete.label} » sera supprimée définitivement du bien.` : ''}
          confirmLabel="Supprimer"
          tone="danger"
          loading={busyId !== null}
          onConfirm={() => {
            if (toDelete) void act(toDelete.id, onDelete(toDelete.id));
          }}
        />
      ) : null}
    </>
  );
}

export interface PhotoAddDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  pending: boolean;
  onAdd: (files: File[]) => Outcome;
  accept: readonly string[];
}

export function PhotoAddDialog({ open, onOpenChange, pending, onAdd, accept }: PhotoAddDialogProps) {
  const [picked, setPicked] = useState<PickedFile[]>([]);
  const [uploading, setUploading] = useState(false);
  const [uploadError, setUploadError] = useState<string | null>(null);

  const closeAdding = () => {
    onOpenChange(false);
    setPicked([]);
    setUploadError(null);
  };

  const submit = async () => {
    setUploadError(null);
    setUploading(true);
    try {
      await onAdd(picked.map((item) => item.file));
      closeAdding();
    } catch (error) {
      setUploadError(errorMessage(error));
    } finally {
      setUploading(false);
    }
  };

  return (
    <Dialog open={open} onOpenChange={(next) => { if (next) onOpenChange(true); else closeAdding(); }}>
      <DialogContent title="Ajouter des photos" description={`JPEG, PNG ou WebP, ${String(PHOTO_MAX_MEGABYTES)} Mo au maximum par fichier.`}>
        <div className="flex flex-col gap-3 p-4">
          <FilePicker
            label="Déposer les photos ici"
            hint={`JPEG, PNG ou WebP, ${String(PHOTO_MAX_MEGABYTES)} Mo au maximum`}
            accept={accept}
            maxBytes={PHOTO_MAX_BYTES}
            multiple
            onPick={(files) => { setPicked((current) => [...current, ...files.filter((file) => !current.some((item) => item.name === file.name))]); }}
          />
          {picked.length > 0 ? <p className="text-body text-fg">{picked.map((item) => item.name).join(', ')}</p> : null}
          {uploadError ? <Alert tone="danger" title="Les photos n’ont pas toutes été ajoutées">{uploadError}</Alert> : null}
          <div className="flex flex-wrap justify-end gap-2">
            <Button variant="ghost" onClick={closeAdding}>
              Annuler
            </Button>
            <Button disabled={picked.length === 0} loading={pending || uploading} onClick={() => { void submit(); }}>
              Ajouter
            </Button>
          </div>
        </div>
      </DialogContent>
    </Dialog>
  );
}
