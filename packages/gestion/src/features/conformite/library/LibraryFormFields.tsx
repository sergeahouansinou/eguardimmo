'use client';

import { Alert, Card, CardTitle, Checkbox, Chip, Select, TextField, Textarea } from '@eguardimmo/ui';
import type { SelectOption } from '@eguardimmo/ui';
import { LinkButton } from '../../locataires/kit';
import { LibraryFileZone } from './LibraryFileZone';
import { libraryKindLabel, librarySubjectLabel } from './labels';
import { LIBRARY_KINDS } from './model';
import type { LibraryKind } from './model';
import { libraryPaths } from './paths';
import { OPTIONAL_SUBJECT_TYPES, REQUIRED_SUBJECT, effectiveSubjectType } from './validation';
import type { LibraryFormErrors, LibraryFormValues, OptionalSubjectType } from './validation';

export interface SubjectOptions {
  units: readonly SelectOption[];
  leases: readonly SelectOption[];
  mandates: readonly SelectOption[];
  mandants: readonly SelectOption[];
}

const kindOptions = LIBRARY_KINDS.map((kind) => ({ value: kind, label: libraryKindLabel[kind] }));
const typeLabel = (type: OptionalSubjectType): string => {
  if (type === 'none') return 'Aucun objet';
  return type === 'party' ? 'Mandant' : librarySubjectLabel[type];
};
const isKind = (value: string): value is LibraryKind => LIBRARY_KINDS.some((kind) => kind === value);
const isSubjectType = (value: string): value is OptionalSubjectType => OPTIONAL_SUBJECT_TYPES.some((type) => type === value);

const targetLabel: Readonly<Record<string, { label: string; placeholder: string }>> = {
  party: { label: 'Mandant *', placeholder: 'Choisir un mandant, ex. Marc Chevalier' },
  unit: { label: 'Bien *', placeholder: 'Choisir un bien, ex. Studio 4' },
  lease: { label: 'Bail *', placeholder: 'Choisir un bail, ex. BL-2026-0001' },
  mandate: { label: 'Mandat *', placeholder: 'Choisir un mandat, ex. M-2026-0012' },
};

export interface LibraryFormFieldsProps {
  form: LibraryFormValues;
  errors: LibraryFormErrors;
  options: SubjectOptions;
  multiple: boolean;
  onMultiple: (multiple: boolean) => void;
  onChange: (patch: Partial<LibraryFormValues>) => void;
}

export function LibraryFormFields({ form, errors, options, multiple, onMultiple, onChange }: LibraryFormFieldsProps) {
  const type = effectiveSubjectType(form);
  const forced = form.kind !== '' && REQUIRED_SUBJECT[form.kind] !== undefined;
  const targets = { party: options.mandants, unit: options.units, lease: options.leases, mandate: options.mandates, none: [], organization: [] }[type];
  const typeOptions = OPTIONAL_SUBJECT_TYPES.filter((value) => value !== 'party' || options.mandants.length > 0).map((value) => ({ value, label: typeLabel(value) }));
  const chooseKind = (kind: LibraryKind) => {
    const moved = effectiveSubjectType({ kind, subjectType: form.subjectType }) !== type;
    onChange(moved ? { kind, targetId: '' } : { kind });
  };
  const wording = targetLabel[type];
  return (
    <>
      <Card id="library-file" role="region" aria-labelledby="library-file-title" className="scroll-mt-4 gap-3 px-4 py-3">
        <CardTitle as="h2" id="library-file-title">Fichier</CardTitle>
        <div className="flex flex-wrap items-center gap-2">
          <span className="text-caption text-fg-subtle">Remplir plus vite</span>
          <Chip pressed={multiple} onClick={() => { onMultiple(!multiple); }}>Glisser plusieurs fichiers</Chip>
        </div>
        <LibraryFileZone files={form.files} multiple={multiple} onFiles={(files) => { onChange({ files }); }} {...(errors.file ? { error: errors.file } : {})} />
      </Card>
      <Card id="library-subject" role="region" aria-labelledby="library-subject-title" className="scroll-mt-4 gap-3 px-4 py-3">
        <CardTitle as="h2" id="library-subject-title">Rattachement</CardTitle>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
          {forced ? null : (
            <Select
              label="Rattaché à"
              placeholder="Choisir l’objet concerné"
              options={typeOptions}
              value={form.subjectType}
              onValueChange={(value) => { if (isSubjectType(value)) onChange({ subjectType: value, targetId: '' }); }}
            />
          )}
          {wording ? (
            <Select
              label={wording.label}
              placeholder={wording.placeholder}
              options={targets}
              value={form.targetId}
              onValueChange={(value) => { onChange({ targetId: value }); }}
              searchable
              searchPlaceholder="Rechercher"
              emptyLabel="Aucun résultat"
              {...(errors.subject ? { error: errors.subject } : {})}
            />
          ) : null}
          <Select
            label="Catégorie *"
            placeholder="Choisir la catégorie du document"
            options={kindOptions}
            value={form.kind}
            onValueChange={(value) => { if (isKind(value)) chooseKind(value); }}
            {...(errors.kind ? { error: errors.kind } : {})}
          />
          <TextField
            label="Nom affiché"
            placeholder="Ex. : Devis plomberie, Studio 4"
            hint={form.files.length > 1 ? 'Chaque fichier garde son nom.' : 'Facultatif, 120 caractères au maximum. Par défaut, le nom du fichier.'}
            autoComplete="off"
            disabled={form.files.length > 1}
            value={form.displayName}
            onChange={(event) => { onChange({ displayName: event.target.value }); }}
            {...(errors.displayName ? { error: errors.displayName } : {})}
          />
        </div>
        {form.kind === '' ? <p className="text-caption text-fg-subtle">Un mandat se rattache à un mandat, un bail à un bail ; les autres catégories peuvent n’avoir aucun objet.</p> : null}
        {errors.subject && !wording ? <p role="alert" className="text-caption text-fg-danger">{errors.subject}</p> : null}
        <Textarea
          label="Description"
          placeholder="Ex. : devis pour la fuite sous l’évier, 380 € TTC."
          rows={3}
          hint={form.files.length > 1 ? 'Facultatif. La même description est reprise sur chaque fichier.' : 'Facultatif, 1000 caractères au maximum.'}
          value={form.description}
          onChange={(event) => { onChange({ description: event.target.value }); }}
          {...(errors.description ? { error: errors.description } : {})}
        />
      </Card>
      <Card id="library-keep" role="region" aria-labelledby="library-keep-title" className="scroll-mt-4 gap-3 px-4 py-3">
        <CardTitle as="h2" id="library-keep-title">Conservation et validité</CardTitle>
        <TextField
          label="Conserver jusqu’au"
          type="date"
          placeholder="AAAA-MM-JJ"
          hint="Facultatif. Le document ne pourra pas être supprimé avant cette date."
          value={form.retentionUntil}
          onChange={(event) => { onChange({ retentionUntil: event.target.value }); }}
          {...(errors.retentionUntil ? { error: errors.retentionUntil } : {})}
        />
        <Checkbox label="Ce document a une date de validité (diagnostic, attestation…)" checked={form.hasExpiry} onChange={(event) => { onChange({ hasExpiry: event.target.checked }); }} />
        {form.hasExpiry ? (
          <Alert tone="warning" title="À déposer comme pièce de conformité">
            Un diagnostic ou une pièce de conformité avec une échéance se dépose depuis la conformité : vous recevez ainsi des rappels avant son expiration.
            <span className="mt-2 flex"><LinkButton href={libraryPaths.certificates} size="sm">Ajouter une pièce de conformité</LinkButton></span>
          </Alert>
        ) : null}
      </Card>
    </>
  );
}
