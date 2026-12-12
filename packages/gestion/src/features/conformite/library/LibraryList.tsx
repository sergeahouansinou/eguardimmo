'use client';

import { Alert, Button, Card, CardTitle, EmptyState, Tab, TabList, TabPanel, Table, TableBody, TableHead, TableHeaderCell, TableRow, Tabs } from '@eguardimmo/ui';
import { FileSearch, FileText } from 'lucide-react';
import { useState } from 'react';
import { saveBlob } from '../../finances/rent/download';
import { ListLoading, LinkButton, errorMessage, useNotify } from '../../locataires/kit';
import { downloadName } from '../files';
import { useSubjectChoices } from '../useSubjects';
import { useArchiveLibraryDocument, useLibraryDownload, useLibraryEntries, useLibraryPermissions, useRestoreLibraryDocument } from './hooks';
import { librarySubjectLabel } from './labels';
import { NO_FILTER, isFiltered, matchesFilters } from './filterState';
import type { LibraryFilterState } from './filterState';
import type { LibraryEntry, LibraryKind, LibrarySubject } from './model';
import { ArchiveConfirm } from './ArchiveConfirm';
import { LibraryFilters } from './LibraryFilters';
import { LibraryRow } from './LibraryRow';
import { libraryPaths } from './paths';

const ACTIVE = 'actifs';
const ARCHIVES = 'archives';

export function LibraryList({ mandateLabelOf }: { mandateLabelOf?: (mandateId: string) => string | null }) {
  const [kind, setKind] = useState<LibraryKind | null>(null);
  const [archived, setArchived] = useState(false);
  const [filters, setFilters] = useState<LibraryFilterState>(NO_FILTER);
  const [pendingArchive, setPendingArchive] = useState<LibraryEntry | null>(null);
  const permissions = useLibraryPermissions();
  const entries = useLibraryEntries({ kind, archived });
  const choices = useSubjectChoices();
  const download = useLibraryDownload();
  const archive = useArchiveLibraryDocument();
  const restore = useRestoreLibraryDocument();
  const notify = useNotify();

  const subjectLabel = (subject: LibrarySubject | null): string => {
    if (subject === null) return 'Aucun objet';
    if (subject.type === 'mandate') return mandateLabelOf?.(subject.id) ?? librarySubjectLabel.mandate;
    if (subject.type === 'unit' || subject.type === 'lease') return choices.labelOf({ type: subject.type, id: subject.id });
    return librarySubjectLabel[subject.type];
  };

  const rows = entries.items.map((entry) => ({ entry, subject: subjectLabel(entry.file.subject) })).filter(({ entry, subject }) => matchesFilters(entry, subject, filters));
  const narrowed = isFiltered(filters);

  const fail = (title: string, error: unknown) => { notify({ tone: 'danger', title, description: errorMessage(error) }); };
  const onDownload = (entry: LibraryEntry) => {
    download.mutate(entry, {
      onSuccess: ({ blob, mimeType }) => { saveBlob(blob, downloadName([entry.file.name.replace(/\.[A-Za-z0-9]+$/, '')], mimeType)); },
      onError: (error) => { fail('Téléchargement impossible', error); },
    });
  };
  const onRestore = (entry: LibraryEntry) => {
    restore.mutate(entry, {
      onSuccess: () => { notify({ title: 'Document restauré', description: `« ${entry.file.name} » est de nouveau dans la bibliothèque.` }); },
      onError: (error) => { fail('Restauration impossible', error); },
    });
  };
  const confirmArchive = () => {
    const entry = pendingArchive;
    if (entry === null) return;
    archive.mutate(entry, {
      onSuccess: () => {
        setPendingArchive(null);
        notify({ title: 'Document archivé', description: `« ${entry.file.name} » est conservé dans les archives, rien n’est supprimé.` });
      },
      onError: (error) => {
        setPendingArchive(null);
        fail('Archivage impossible', error);
      },
    });
  };

  const resetFilters = () => { setFilters(NO_FILTER); setKind(null); };
  const empty = !entries.isPending && !entries.isError && entries.items.length === 0;
  const noMatch = !entries.isPending && !entries.isError && entries.items.length > 0 && rows.length === 0;

  return (
    <Card role="region" aria-labelledby="library-title" className="gap-3">
      <CardTitle as="h2" id="library-title">Liste des documents</CardTitle>
      <Tabs value={archived ? ARCHIVES : ACTIVE} defaultValue={ACTIVE} onValueChange={(value) => { setArchived(value === ARCHIVES); }}>
        <TabList aria-label="État des documents">
          <Tab value={ACTIVE}>Actifs</Tab>
          <Tab value={ARCHIVES}>Archives</Tab>
        </TabList>
        <TabPanel value={archived ? ARCHIVES : ACTIVE} className="flex min-w-0 flex-col gap-3">
          <LibraryFilters kind={kind} filters={filters} onKind={setKind} onFilters={setFilters} />
          {narrowed && entries.hasMore ? <p className="text-caption text-fg-subtle">La recherche et le filtre « Rattaché à » portent sur les documents déjà chargés ; chargez la suite pour les étendre.</p> : null}
          {entries.isError ? (
            <Alert tone="danger" title="La bibliothèque n’a pas pu être chargée">
              <span className="block">{errorMessage(entries.error)}</span>
              <Button variant="secondary" size="sm" className="mt-2" onClick={entries.retry}>Réessayer</Button>
            </Alert>
          ) : null}
          {entries.isPending && !entries.isError ? <ListLoading label="Chargement de la bibliothèque" /> : null}
          {empty ? (
            <EmptyState
              icon={FileText}
              title={archived ? 'Aucun document archivé' : 'Aucun document dans la bibliothèque'}
              description={archived ? 'Les documents archivés apparaissent ici ; ils peuvent être restaurés.' : 'Déposez un mandat, un bail, un diagnostic ou une photo pour le retrouver ici.'}
            >
              {permissions.write && !archived ? <LinkButton href={libraryPaths.add} variant="primary">Ajouter un document</LinkButton> : null}
            </EmptyState>
          ) : null}
          {noMatch ? (
            <EmptyState icon={FileSearch} title="Aucun document ne correspond" description="Modifiez la recherche ou les filtres.">
              <Button variant="secondary" onClick={resetFilters}>Réinitialiser les filtres</Button>
            </EmptyState>
          ) : null}
          {rows.length > 0 ? (
            <Table aria-label="Documents de la bibliothèque">
              <TableHead>
                <TableRow>
                  <TableHeaderCell>Fichier</TableHeaderCell>
                  <TableHeaderCell>Rattaché à</TableHeaderCell>
                  <TableHeaderCell>Catégorie</TableHeaderCell>
                  <TableHeaderCell>Analyse antivirus</TableHeaderCell>
                  <TableHeaderCell numeric>Taille</TableHeaderCell>
                  <TableHeaderCell>Date</TableHeaderCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {rows.map(({ entry, subject }) => (
                  <LibraryRow
                    key={entry.id}
                    entry={entry}
                    subjectLabel={subject}
                    canWrite={permissions.write}
                    onDownload={onDownload}
                    onArchive={setPendingArchive}
                    onRestore={onRestore}
                  />
                ))}
              </TableBody>
            </Table>
          ) : null}
          {entries.hasMore ? (
            <div className="flex justify-center border-t border-line pt-2">
              <Button variant="secondary" loading={entries.isLoadingMore} onClick={entries.loadMore}>Charger plus</Button>
            </div>
          ) : null}
        </TabPanel>
      </Tabs>
      <ArchiveConfirm entry={pendingArchive} pending={archive.isPending} onCancel={() => { setPendingArchive(null); }} onConfirm={confirmArchive} />
    </Card>
  );
}
