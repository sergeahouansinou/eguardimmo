'use client';

import { Alert, Button, Card, CardTitle, PageHeader } from '@eguardimmo/ui';
import type { SelectOption } from '@eguardimmo/ui';
import { useState } from 'react';
import { LinkButton, noticeAfterNavigation, useGestionNavigation } from '../../locataires/kit';
import { todayIso } from '../../locataires/kit/dates';
import { useSubjectChoices } from '../useSubjects';
import { libraryFailure } from './formErrors';
import type { LibraryFailure } from './formErrors';
import { useFileLibraryDocument, useLibraryPermissions } from './hooks';
import type { LibraryEntry } from './model';
import { LibraryFormFields } from './LibraryFormFields';
import { LibrarySectionNav } from './LibrarySectionNav';
import { issuedDocumentLinks, libraryPaths } from './paths';
import { EMPTY_LIBRARY_FORM, requiredProgress, requiredProgressLabel, toNewDocuments, validateLibraryForm } from './validation';
import type { LibraryFormValues } from './validation';

const NO_FAILURE: LibraryFailure = { fields: {}, general: null };

export function LibraryAddPage({ mandateOptions = [], mandantOptions = [] }: { mandateOptions?: readonly SelectOption[]; mandantOptions?: readonly SelectOption[] }) {
  const permissions = useLibraryPermissions();
  const choices = useSubjectChoices();
  const file = useFileLibraryDocument();
  const { Link, push } = useGestionNavigation();
  const [form, setForm] = useState<LibraryFormValues>(EMPTY_LIBRARY_FORM);
  const [submitted, setSubmitted] = useState(false);
  const [failure, setFailure] = useState<LibraryFailure>(NO_FAILURE);
  const [multiple, setMultiple] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  const local = validateLibraryForm(form, choices.organizationId, todayIso());
  const errors = submitted ? { ...failure.fields, ...local } : failure.fields;
  const update = (patch: Partial<LibraryFormValues>) => {
    setForm((current) => ({ ...current, ...patch }));
    setFailure(NO_FAILURE);
  };

  const changeMultiple = (next: boolean) => {
    setMultiple(next);
    if (!next && form.files.length > 1) update({ files: form.files.slice(0, 1) });
  };

  const submit = async () => {
    setSubmitted(true);
    setFailure(NO_FAILURE);
    const documents = toNewDocuments(form, choices.organizationId);
    if (Object.keys(local).length > 0 || documents.length === 0) return;
    const filed: LibraryEntry[] = [];
    setSubmitting(true);
    for (const document of documents) {
      try {
        filed.push(await file.mutateAsync(document));
      } catch (error) {
        const failed = libraryFailure(error);
        const remaining = form.files.slice(filed.length);
        setForm((current) => ({ ...current, files: remaining }));
        setSubmitting(false);
        if (documents.length === 1) {
          setFailure(failed);
          return;
        }
        const reason = failed.general ?? Object.values(failed.fields).join(' ');
        setFailure({ fields: {}, general: `${String(filed.length)} sur ${String(documents.length)} déposés. « ${document.file.name} » n’a pas été déposé : ${reason}` });
        return;
      }
    }
    setSubmitting(false);
    const [first] = filed;
    noticeAfterNavigation(
      filed.length === 1 && first
        ? { title: 'Document déposé', description: `« ${first.file.name} » est dans la bibliothèque ; l’analyse antivirus est en cours.` }
        : { title: 'Documents déposés', description: `${String(filed.length)} documents sont dans la bibliothèque ; l’analyse antivirus est en cours.` },
    );
    push(libraryPaths.documents);
  };

  return (
    <form noValidate className="flex min-w-0 flex-col gap-3" onSubmit={(event) => { event.preventDefault(); void submit(); }}>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Documents', href: libraryPaths.documents }, { label: 'Ajouter un document' }]}
        title="Ajouter un document"
        subtitle="Déposez le fichier, puis rattachez-le à un mandant, un mandat, un bail ou un bien."
      />
      {permissions.write ? null : <Alert tone="warning" title="Dépôt réservé">Votre rôle ne permet pas de déposer un document.</Alert>}
      {failure.general ? <Alert tone="danger" title="Le document n’a pas été déposé">{failure.general}</Alert> : null}
      <LibrarySectionNav />
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <div className="flex min-w-0 flex-col gap-3">
          <LibraryFormFields form={form} errors={errors} options={{ units: choices.unitOptions, leases: choices.leaseOptions, mandates: mandateOptions, mandants: mandantOptions }} multiple={multiple} onMultiple={changeMultiple} onChange={update} />
        </div>
        <div className="flex min-w-0 flex-col gap-3">
          <Card id="library-share" role="region" aria-labelledby="library-share-title" className="scroll-mt-4 gap-2 px-4 py-3">
            <CardTitle as="h2" id="library-share-title">Partage</CardTitle>
            <p className="text-body text-fg-muted">Le document est déposé en interne : il reste visible par l’équipe de l’agence seulement.</p>
          </Card>
          <Card role="region" aria-labelledby="library-elsewhere-title" className="gap-2 px-4 py-3">
            <CardTitle as="h2" id="library-elsewhere-title">Pièces produites ailleurs</CardTitle>
            <p className="text-caption text-fg-subtle">Ces pièces ne se déposent pas ici : elles sont émises par leur écran.</p>
            <ul className="flex flex-col">
              {issuedDocumentLinks.map((item) => (
                <li key={item.href} className="border-t border-line first:border-t-0">
                  <Link href={item.href} className="flex min-h-6 items-center py-1 text-body text-action-on-subtle underline-offset-2 hover:underline">{item.label}</Link>
                </li>
              ))}
            </ul>
          </Card>
        </div>
      </div>
      <div className="flex flex-wrap items-center justify-between gap-2">
        <p role="status" className="text-caption text-fg-subtle">{requiredProgressLabel(requiredProgress(form))}</p>
        <div className="flex flex-wrap justify-end gap-2">
          <LinkButton href={libraryPaths.documents}>Annuler</LinkButton>
          <Button type="submit" variant="primary" loading={submitting} disabled={!permissions.write || form.hasExpiry}>Déposer le document</Button>
        </div>
      </div>
    </form>
  );
}
