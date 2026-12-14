'use client';

import { Button, Icon, IconButton } from '@eguardimmo/ui';
import { Upload, X } from 'lucide-react';
import { useId, useState } from 'react';
import type { RefObject } from 'react';
import { MAX_FILE_BYTES } from '../api/maintenancePayloads';

export const MAX_PHOTOS = 5;
const PHOTO_TYPES = ['image/jpeg', 'image/png'];

const refusal = (file: File): string | null => {
  if (!PHOTO_TYPES.includes(file.type)) return 'Format non accepté : choisissez une photo JPEG ou PNG.';
  if (file.size > MAX_FILE_BYTES) return 'La photo dépasse 10 Mo.';
  return null;
};

export function PhotosDrop({ photos, onChange, inputRef }: { photos: readonly File[]; onChange: (photos: readonly File[]) => void; inputRef: RefObject<HTMLInputElement | null> }) {
  const inputId = useId();
  const [problem, setProblem] = useState<string | null>(null);

  const add = (files: readonly File[]) => {
    const rejected = files.map(refusal).find((message) => message !== null);
    const accepted = files.filter((file) => refusal(file) === null);
    const room = MAX_PHOTOS - photos.length;
    setProblem(rejected ?? (accepted.length > room ? `${String(MAX_PHOTOS)} photos au maximum.` : null));
    onChange([...photos, ...accepted.slice(0, room)]);
  };

  return (
    <div className="flex flex-col gap-2">
      <div
        role="presentation"
        className="flex flex-col items-center gap-1.5 rounded-lg border border-dashed border-line-control px-4 py-5 text-center"
        onDragOver={(event) => { event.preventDefault(); }}
        onDrop={(event) => {
          event.preventDefault();
          add([...event.dataTransfer.files]);
        }}
      >
        <Icon icon={Upload} size={20} className="text-fg-subtle" />
        <label htmlFor={inputId} className="text-body-strong text-fg">Ajouter des photos</label>
        <span className="text-caption text-fg-subtle">JPG ou PNG, 10 Mo au maximum</span>
        <input
          ref={inputRef}
          id={inputId}
          type="file"
          multiple
          accept={PHOTO_TYPES.join(',')}
          className="sr-only"
          onChange={(event) => {
            add([...(event.target.files ?? [])]);
            event.target.value = '';
          }}
        />
        <Button variant="secondary" size="sm" disabled={photos.length >= MAX_PHOTOS} onClick={() => { inputRef.current?.click(); }}>Choisir des fichiers</Button>
      </div>
      {problem ? <span role="alert" className="text-caption text-fg-danger">{problem}</span> : null}
      {photos.length > 0 ? (
        <ul aria-label="Photos ajoutées" className="flex flex-col gap-1">
          {photos.map((photo, index) => (
            <li key={`${photo.name}-${String(index)}`} className="flex items-center gap-2 rounded-md border border-line px-3 py-1.5">
              <span className="min-w-0 flex-1 truncate text-body">{photo.name}</span>
              <IconButton label={`Retirer la photo ${photo.name}`} icon={X} onClick={() => { onChange(photos.filter((_, position) => position !== index)); }} />
            </li>
          ))}
        </ul>
      ) : null}
    </div>
  );
}
