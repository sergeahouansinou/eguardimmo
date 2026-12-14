'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Button, ColumnsMenu, FilterBar, ListCard, ListTabs } from '@eguardimmo/ui';
import { Archive, ArchiveRestore, Download, FileText } from 'lucide-react';
import { useState } from 'react';
import { saveBlob } from '../../finances/rent/download';
import { plural } from '../../finances/recovery/debtLabels';
import { useDebounced } from '../../locataires/agency/hooks';
import { LinkButton, errorMessage, useNotify } from '../../locataires/kit';
import type { ActionItem } from '../../locataires/kit/ActionMenu';
import { nextSorting } from '../../register/model';
import { RegisterFooter, RegisterState } from '../../register/RegisterState';
import { downloadName } from '../files';
import { ArchiveConfirm } from './ArchiveConfirm';
import { useArchiveLibraryDocument, useLibraryDownload, useLibraryPermissions, useLibraryRegister, useRestoreLibraryDocument } from './hooks';
import { isReadable } from './labels';
import { LIBRARY_COLUMNS, LibraryTable } from './LibraryTable';
import { LibraryListFilters, LibraryTokens } from './LibraryListFilters';
import { libraryPaths } from './paths';
import { DEFAULT_LIBRARY_CRITERIA, REGISTER_VIEWS, hasLibraryFilters, libraryCriteriaFromSaved, libraryRegisterQuery } from './register';
import type { LibraryCriteria, LibraryRegisterRow, LibrarySort } from './register';

const VIEW_LABELS: Readonly<Record<(typeof REGISTER_VIEWS)[number], string>> = { active: 'Actifs', archived: 'Archives' };

export function LibraryList() {
  const permissions = useLibraryPermissions();
  const [criteria, setCriteria] = useState<LibraryCriteria>(DEFAULT_LIBRARY_CRITERIA);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(() => LIBRARY_COLUMNS.map((column) => column.value));
  const [pendingArchive, setPendingArchive] = useState<LibraryRegisterRow | null>(null);
  const search = useDebounced(criteria.search);
  const register = useLibraryRegister({ ...libraryRegisterQuery({ ...criteria, search }, permissions.write), page, per_page: perPage });
  const download = useLibraryDownload();
  const archive = useArchiveLibraryDocument();
  const restore = useRestoreLibraryDocument();
  const notify = useNotify();
  const data = register.data;
  const rows = data?.data ?? [];

  const change = (patch: Partial<LibraryCriteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
  };
  const reset = () => { change({ ...DEFAULT_LIBRARY_CRITERIA, view: criteria.view }); };

  const fail = (title: string, error: unknown) => { notify({ tone: 'danger', title, description: errorMessage(error) }); };
  const onDownload = (row: LibraryRegisterRow) => {
    download.mutate(row, {
      onSuccess: ({ blob, mimeType }) => { saveBlob(blob, downloadName([row.file.name.replace(/\.[A-Za-z0-9]+$/, '')], mimeType)); },
      onError: (error) => { fail('Téléchargement impossible', error); },
    });
  };
  const onRestore = (row: LibraryRegisterRow) => {
    restore.mutate(row, {
      onSuccess: () => { notify({ title: 'Document restauré', description: `« ${row.file.name} » est de nouveau dans la bibliothèque.` }); },
      onError: (error) => { fail('Restauration impossible', error); },
    });
  };
  const confirmArchive = () => {
    const row = pendingArchive;
    if (row === null) return;
    archive.mutate(row, {
      onSuccess: () => {
        setPendingArchive(null);
        notify({ title: 'Document archivé', description: `« ${row.file.name} » est conservé dans les archives, rien n’est supprimé.` });
      },
      onError: (error) => {
        setPendingArchive(null);
        fail('Archivage impossible', error);
      },
    });
  };

  const actionsFor = (row: LibraryRegisterRow): ActionItem[] => [
    ...(isReadable(row.file.scan_status) ? [{ id: 'download', label: 'Télécharger', icon: Download, onSelect: () => { onDownload(row); } }] : []),
    ...(permissions.write && row.archived_at === null ? [{ id: 'archive', label: 'Archiver', icon: Archive, onSelect: () => { setPendingArchive(row); } }] : []),
    ...(permissions.write && row.archived_at !== null ? [{ id: 'restore', label: 'Restaurer', icon: ArchiveRestore, onSelect: () => { onRestore(row); } }] : []),
  ];

  return (
    <ListCard aria-label="Liste des documents">
      <ListTabs
        label="État des documents"
        value={criteria.view}
        onValueChange={(next) => { change({ view: REGISTER_VIEWS.find((view) => view === next) ?? 'active' }); }}
        tabs={REGISTER_VIEWS.map((view) => ({ value: view, label: VIEW_LABELS[view], count: data?.counts[view] }))}
        end={<SavedViews screen="documents" filters={{ ...criteria }} onApply={(saved) => { change(libraryCriteriaFromSaved(saved)); }} />}
      >
        <FilterBar
          summary={data ? plural(data.meta.total, 'document', 'documents') : null}
          end={
            <ColumnsMenu
              columns={LIBRARY_COLUMNS.filter((column) => permissions.write || column.sharingOnly !== true).map((column) => ({ value: column.value, label: column.label, locked: column.locked ?? false }))}
              visible={columns}
              onChange={setColumns}
            />
          }
        >
          <LibraryListFilters criteria={criteria} facets={data?.facets} canReadSharing={permissions.write} onChange={change} />
        </FilterBar>
        <LibraryTokens criteria={criteria} facets={data?.facets} onChange={change} onClearAll={reset} />
        <RegisterState
          rows={data?.data.length}
          isError={register.isError}
          errorTitle="La bibliothèque n’a pas pu être chargée"
          loadingLabel="Chargement de la bibliothèque"
          filtered={hasLibraryFilters(criteria)}
          onReset={reset}
          empty={{
            icon: FileText,
            title: criteria.view === 'archived' ? 'Aucun document archivé' : 'Aucun document dans la bibliothèque',
            description: criteria.view === 'archived' ? 'Les documents archivés apparaissent ici ; ils peuvent être restaurés.' : 'Déposez un mandat, un bail, un diagnostic ou une photo pour le retrouver ici.',
            action: permissions.write && criteria.view === 'active' ? <LinkButton href={libraryPaths.add} variant="primary">Ajouter un document</LinkButton> : null,
          }}
        >
          <LibraryTable
            rows={rows}
            visible={columns}
            canReadSharing={permissions.write}
            criteria={criteria}
            onSort={(sort) => { change(nextSorting<LibrarySort>(criteria, sort, ['filed_on', 'size'])); }}
            actionsFor={actionsFor}
          />
        </RegisterState>
        {register.isError ? <div className="flex justify-center p-3"><Button variant="secondary" size="sm" onClick={register.refetch}>Réessayer</Button></div> : null}
        {data && rows.length > 0 ? <RegisterFooter meta={data.meta} shown={rows.length} onPage={setPage} onPerPage={(size) => { setPerPage(size); setPage(1); }} /> : null}
      </ListTabs>
      <ArchiveConfirm entry={pendingArchive} pending={archive.isPending} onCancel={() => { setPendingArchive(null); }} onConfirm={confirmArchive} />
    </ListCard>
  );
}
