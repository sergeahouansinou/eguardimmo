'use client';

import { PageHeader } from '@eguardimmo/ui';
import { FilePlus } from 'lucide-react';
import { LinkButton, useGestionNavigation } from '../../locataires/kit';
import { DocumentsPage as ConformiteJustificatifs } from '../DocumentsPage';
import { useLibraryPermissions } from './hooks';
import { LibraryList } from './LibraryList';
import { libraryPaths } from './paths';

export function LibraryPage() {
  const permissions = useLibraryPermissions();
  const { Link } = useGestionNavigation();
  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Suivi' }, { label: 'Documents' }]}
        title="Documents"
        subtitle="Chaque document est rattaché à un mandant, un bien ou à l’agence, avec son partage."
        actions={permissions.write ? <LinkButton href={libraryPaths.add} variant="primary" icon={FilePlus}>Ajouter un document</LinkButton> : null}
      />
      <LibraryList />
      <section aria-labelledby="conformity-files-title" className="flex flex-col gap-2">
        <h2 id="conformity-files-title" className="text-block-title text-fg">Justificatifs de conformité</h2>
        <ConformiteJustificatifs embedded />
      </section>
    </>
  );
}
