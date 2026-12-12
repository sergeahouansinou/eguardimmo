'use client';

import { Alert, Button, Card, IconButton, Select, Textarea, TextField } from '@eguardimmo/ui';
import { X } from 'lucide-react';
import { useRef, useState } from 'react';
import { FilePicker, PageHeader, Steps, errorMessage, noticeAfterNavigation, useGestionNavigation } from '../locataires/kit';
import { links } from '../locataires/kit/links';
import { MAX_FILE_BYTES } from './api/maintenancePayloads';
import { stableKey } from './dialogs/common';
import { useMaintenanceMutation, useNatureTerms, useUnitChoices } from './hooks';
import { MaintenanceGate } from './MaintenanceGate';
import { priorityBadge } from './labels';
import { PRIORITIES } from './model';
import type { Priority } from './model';
import { maintenancePaths } from './paths';

const priorityOptions = PRIORITIES.map((value) => ({ value, label: priorityBadge[value].label }));
const isPriority = (value: string): value is Priority => PRIORITIES.some((candidate) => candidate === value);

const MAX_PHOTOS = 5;
const PHOTO_TYPES = ['image/jpeg', 'image/png'];
const STEPS = ['Intervention', 'Photos'];

const validatePhoto = (file: File): string | null => {
  if (!PHOTO_TYPES.includes(file.type)) return 'Format non accepté : choisissez une photo JPEG ou PNG.';
  if (file.size > MAX_FILE_BYTES) return 'La photo dépasse 10 Mo.';
  return null;
};

export function requiredFieldsLabel(filled: number, total: number): string {
  return `${String(filled)} ${filled > 1 ? 'champs obligatoires' : 'champ obligatoire'} sur ${String(total)} ${total > 1 ? 'remplis' : 'rempli'}`;
}

export function InterventionFormPage() {
  return (
    <MaintenanceGate>
      <InterventionForm />
    </MaintenanceGate>
  );
}

function InterventionForm() {
  const { push } = useGestionNavigation();
  const create = useMaintenanceMutation((source, input: Parameters<typeof source.create>[0]) => source.create(input));
  const upload = useMaintenanceMutation((source, input: { id: string; file: File }) => source.uploadFile(input.id, { file: input.file, kind: 'photo_before', visibleToOwner: false, visibleToTenant: false }));
  const units = useUnitChoices('');
  const natures = useNatureTerms();
  const attempt = useRef<{ signature: string; key: string } | null>(null);
  const [unitId, setUnitId] = useState('');
  const [natureTermId, setNatureTermId] = useState('');
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [room, setRoom] = useState('');
  const [availability, setAvailability] = useState('');
  const [priority, setPriority] = useState<Priority>('normal');
  const [photos, setPhotos] = useState<readonly File[]>([]);
  const [submitting, setSubmitting] = useState(false);
  const [failure, setFailure] = useState<string | null>(null);

  const required = [unitId !== '', natureTermId !== '', title.trim() !== '', description.trim() !== '', true];
  const filled = required.filter(Boolean).length;
  const complete = filled === required.length;

  const submit = async () => {
    setFailure(null);
    setSubmitting(true);
    try {
      const signature = JSON.stringify([unitId, natureTermId, title, description, room, availability, priority]);
      const created = await create.mutateAsync({ idempotencyKey: stableKey(attempt, signature), unitId, natureTermId, title, description, room, availability, priority });
      const refused: string[] = [];
      for (const photo of photos) {
        try {
          await upload.mutateAsync({ id: created.id, file: photo });
        } catch {
          refused.push(photo.name);
        }
      }
      noticeAfterNavigation(
        refused.length === 0
          ? { title: 'Intervention créée' }
          : { tone: 'warning', title: 'Intervention créée', description: `Photos non ajoutées : ${refused.join(', ')}. Ajoutez-les depuis la fiche.` },
      );
      push(maintenancePaths.intervention(created.id));
    } catch (error) {
      setFailure(errorMessage(error));
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, { label: 'Interventions', href: maintenancePaths.interventions }, { label: 'Nouvelle intervention' }]}
        title="Nouvelle intervention"
        subtitle="Une intervention se rattache à un bien sous mandat. Le mandat de gestion est retrouvé automatiquement."
      />
      <Steps steps={STEPS} current={complete ? 1 : 0} label="Étapes de la création" />
      <Card className="max-w-[720px] gap-3">
        <form
          noValidate
          className="flex flex-col gap-3"
          onSubmit={(event) => {
            event.preventDefault();
            void submit();
          }}
        >
          <TextField label="Sujet *" placeholder="Ex. Fuite sous l’évier" maxLength={120} value={title} onChange={(event) => { setTitle(event.target.value); }} />
          <Select label="Bien concerné *" placeholder="Choisir un bien" searchable searchPlaceholder="Rechercher un bien" value={unitId} onValueChange={setUnitId} options={(units.data ?? []).map((unit) => ({ value: unit.id, label: unit.label }))} />
          <Select label="Nature *" placeholder="Choisir une nature" value={natureTermId} onValueChange={setNatureTermId} options={(natures.data ?? []).map((term) => ({ value: term.id, label: term.label }))} />
          <Textarea label="Description *" placeholder="Décrivez le problème constaté" maxLength={1000} rows={4} value={description} onChange={(event) => { setDescription(event.target.value); }} />
          <TextField label="Pièce concernée" placeholder="Ex. Cuisine" maxLength={80} value={room} onChange={(event) => { setRoom(event.target.value); }} />
          <TextField label="Disponibilités du locataire" placeholder="Ex. Soirs après 18 h" maxLength={200} value={availability} onChange={(event) => { setAvailability(event.target.value); }} />
          <Select label="Priorité *" placeholder="Choisir une priorité" value={priority} onValueChange={(value) => { if (isPriority(value)) setPriority(value); }} options={priorityOptions} />
          <PhotosField photos={photos} onChange={setPhotos} />
          {failure ? <Alert tone="danger" title="Intervention non créée">{failure}</Alert> : null}
          <p className="text-caption text-fg-subtle">{requiredFieldsLabel(filled, required.length)}</p>
          <div className="flex flex-wrap justify-end gap-2">
            <Button variant="ghost" onClick={() => { push(maintenancePaths.interventions); }}>Annuler</Button>
            <Button type="submit" loading={submitting}>Créer l’intervention</Button>
          </div>
        </form>
      </Card>
    </>
  );
}

function PhotosField({ photos, onChange }: { photos: readonly File[]; onChange: (photos: readonly File[]) => void }) {
  return (
    <div className="flex flex-col gap-2">
      {photos.length < MAX_PHOTOS ? (
        <FilePicker
          label="Photos"
          hint="JPG ou PNG, 10 Mo au maximum"
          accept={PHOTO_TYPES.join(',')}
          validate={validatePhoto}
          file={null}
          onFile={(file) => { if (file) onChange([...photos, file]); }}
        />
      ) : (
        <p className="text-caption text-fg-subtle">{`${String(MAX_PHOTOS)} photos au maximum.`}</p>
      )}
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
