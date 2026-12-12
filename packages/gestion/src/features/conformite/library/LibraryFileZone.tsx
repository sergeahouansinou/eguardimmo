'use client';

import { Button, IconButton, Icon } from '@eguardimmo/ui';
import { Upload, X } from 'lucide-react';
import { useId, useRef, useState } from 'react';
import type { DragEvent } from 'react';
import { ACCEPTED_FORMATS_LABEL, ACCEPT_ATTRIBUTE, fileProblem } from '../files';
import { formatSize } from './labels';

export interface LibraryFileZoneProps {
  files: readonly File[];
  multiple: boolean;
  onFiles: (files: File[]) => void;
  error?: string;
}

const sameFile = (a: File, b: File): boolean => a.name === b.name && a.size === b.size && a.lastModified === b.lastModified;

export function LibraryFileZone({ files, multiple, onFiles, error }: LibraryFileZoneProps) {
  const inputId = useId();
  const errorId = `${inputId}-error`;
  const input = useRef<HTMLInputElement>(null);
  const [problem, setProblem] = useState<string | null>(null);
  const [over, setOver] = useState(false);
  const shown = problem ?? error;

  const receive = (received: File[]) => {
    if (received.length === 0) return;
    const candidates = multiple ? received : received.slice(0, 1);
    const refusals = candidates.flatMap((candidate) => {
      const refusal = fileProblem(candidate);
      return refusal === null ? [] : [candidates.length > 1 ? `${candidate.name} : ${refusal}` : refusal];
    });
    setProblem(refusals.length === 0 ? null : refusals.join(' '));
    const accepted = candidates.filter((candidate) => fileProblem(candidate) === null);
    if (accepted.length === 0) return;
    onFiles(multiple ? [...files, ...accepted.filter((candidate) => !files.some((known) => sameFile(known, candidate)))] : accepted);
  };

  const remove = (target: File) => {
    setProblem(null);
    onFiles(files.filter((file) => file !== target));
    if (input.current) input.current.value = '';
  };

  const onDrop = (event: DragEvent<HTMLDivElement>) => {
    event.preventDefault();
    setOver(false);
    receive(Array.from(event.dataTransfer.files));
  };

  return (
    <div className="flex min-w-0 flex-col gap-2">
      <div
        role="presentation"
        data-over={over ? 'true' : undefined}
        onDragOver={(event) => { event.preventDefault(); setOver(true); }}
        onDragLeave={() => { setOver(false); }}
        onDrop={onDrop}
        className="flex flex-col items-center gap-1.5 rounded-lg border border-dashed border-line-control px-4 py-5 text-center data-[over=true]:border-action data-[over=true]:bg-action-subtle"
      >
        <Icon icon={Upload} size={20} className="text-fg-subtle" />
        <label htmlFor={inputId} className="sr-only">Fichier *</label>
        <span className="text-body-strong text-fg">{multiple ? 'Déposer les fichiers ici' : 'Déposer le fichier ici'}</span>
        <span className="text-caption text-fg-subtle">{ACCEPTED_FORMATS_LABEL}</span>
        <input
          ref={input}
          id={inputId}
          type="file"
          multiple={multiple}
          accept={ACCEPT_ATTRIBUTE}
          className="sr-only"
          aria-invalid={shown ? true : undefined}
          aria-describedby={shown ? errorId : undefined}
          onChange={(event) => { receive(Array.from(event.target.files ?? [])); event.target.value = ''; }}
        />
        <Button variant="secondary" size="sm" onClick={() => { input.current?.click(); }}>Parcourir</Button>
      </div>
      {files.length > 0 ? (
        <ul aria-label="Fichiers à déposer" className="flex flex-col divide-y divide-line rounded-sm border border-line">
          {files.map((file) => (
            <li key={`${file.name}-${String(file.size)}-${String(file.lastModified)}`} className="flex min-w-0 items-center justify-between gap-2 px-3 py-1.5">
              <span className="flex min-w-0 flex-col">
                <span className="truncate text-body-strong text-fg" data-testid="file-name">{file.name}</span>
                <span className="text-caption text-fg-subtle">{formatSize(file.size)} · prêt</span>
              </span>
              <IconButton label={`Retirer le fichier ${file.name}`} icon={X} onClick={() => { remove(file); }} />
            </li>
          ))}
        </ul>
      ) : null}
      {shown ? <span id={errorId} role="alert" className="text-caption text-fg-danger">{shown}</span> : null}
    </div>
  );
}
