'use client';

import { Button, IconButton, useToast } from '@eguardimmo/ui';
import { Download } from 'lucide-react';
import { useLibraryDownload } from '../../conformite/library/hooks';
import { libraryKindLabel } from '../../conformite/library/labels';
import type { LibraryEntry } from '../../conformite/library/model';
import { libraryPaths } from '../../conformite/library/paths';
import { saveBlob } from '../../finances/rent/download';
import { ErrorPanel, SkeletonRows } from '../components/QueryState';
import { useBiensEnvironment } from '../environment';
import { formatDate } from '../lib/dates';
import { useUnitDocuments } from './hooks';

const SCAN_NOTES: Record<LibraryEntry['file']['scanStatus'], string | null> = {
  clean: null,
  pending: 'analyse antivirus en cours',
  infected: 'fichier infecté, bloqué',
  unverifiable: 'analyse antivirus impossible',
};

export function UnitDocuments({ unitId }: { unitId: string }) {
  const { Link } = useBiensEnvironment();
  const documents = useUnitDocuments(unitId);
  const download = useLibraryDownload();
  const toast = useToast();

  const open = (entry: LibraryEntry) => {
    download.mutate(entry, {
      onSuccess: (file) => { saveBlob(file.blob, entry.file.name); },
      onError: () => { toast.show({ tone: 'danger', title: 'Téléchargement impossible', description: 'Réessayez dans un instant.' }); },
    });
  };

  if (documents.isError) return <ErrorPanel title="Les documents n’ont pas pu être chargés" onRetry={documents.refetch} />;
  if (documents.isPending) return <SkeletonRows rows={4} label="Chargement des documents" />;
  return (
    <>
      <Button variant="secondary" size="sm" asChild className="self-end">
        <Link href={libraryPaths.add}>Ajouter un document</Link>
      </Button>
      {documents.items.length === 0 ? <p className="text-body text-fg-muted">Aucun document classé sur ce bien.</p> : null}
      <ul className="flex flex-col">
        {documents.items.map((entry) => (
          <li key={entry.id} className="flex min-h-11 items-center gap-2 border-t border-line py-2 first:border-t-0">
            <span className="flex min-w-0 flex-1 flex-col">
              <b className="truncate text-body font-medium text-fg">{entry.file.name}</b>
              <span className="text-caption text-fg-subtle">
                {[libraryKindLabel[entry.kind], formatDate(entry.createdAt), SCAN_NOTES[entry.file.scanStatus]].filter(Boolean).join(' · ')}
              </span>
            </span>
            <IconButton label={`Télécharger ${entry.file.name}`} icon={Download} disabled={entry.file.scanStatus !== 'clean' || download.isPending} onClick={() => { open(entry); }} />
          </li>
        ))}
      </ul>
      {documents.hasMore ? (
        <Button variant="ghost" size="sm" loading={documents.loadingMore} onClick={documents.loadMore} className="self-center">
          Voir plus
        </Button>
      ) : null}
    </>
  );
}
