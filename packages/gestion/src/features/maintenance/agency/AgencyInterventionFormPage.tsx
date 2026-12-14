'use client';

import { Alert, Button, Card, Icon, PageHeader, ProgressBar, Select, Textarea, TextField } from '@eguardimmo/ui';
import { Check, Inbox, Paperclip, X } from 'lucide-react';
import { useRef, useState } from 'react';
import type { ReactNode } from 'react';
import { useGestionNavigation } from '../../locataires/kit';
import { parseMinorUnits } from '../amounts';
import { useInterventionContext, useNatureTerms, useSupplierChoices, useUnitChoices } from '../hooks';
import { requiredFieldsLabel } from '../InterventionFormPage';
import { moneyText, priorityBadge, responsibilityLabel } from '../labels';
import { MaintenanceGate } from '../MaintenanceGate';
import { PRIORITIES, RESPONSIBILITIES } from '../model';
import type { Intervention, Priority, Responsibility } from '../model';
import { maintenancePaths } from '../paths';
import { PhotosDrop } from './PhotosDrop';
import { TenantRequestDialog } from './TenantRequestDialog';
import { useInterventionSubmit } from './useInterventionSubmit';

const priorityOptions = PRIORITIES.map((value) => ({ value, label: priorityBadge[value].label }));
const responsibilityOptions = RESPONSIBILITIES.map((value) => ({ value, label: responsibilityLabel[value] }));

export function AgencyInterventionFormPage() {
  return (
    <MaintenanceGate>
      <InterventionForm />
    </MaintenanceGate>
  );
}

function SectionTitle({ children }: { children: ReactNode }) {
  return <h2 className="text-[16px] leading-6 font-semibold text-fg">{children}</h2>;
}

function InterventionForm() {
  const { Link, push } = useGestionNavigation();
  const units = useUnitChoices('');
  const natures = useNatureTerms();
  const suppliers = useSupplierChoices();
  const { submit, submitting, failure } = useInterventionSubmit();
  const photoInput = useRef<HTMLInputElement>(null);
  const [request, setRequest] = useState<Intervention | null>(null);
  const [picking, setPicking] = useState(false);
  const [unitId, setUnitId] = useState('');
  const [natureTermId, setNatureTermId] = useState('');
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [room, setRoom] = useState('');
  const [availability, setAvailability] = useState('');
  const [priority, setPriority] = useState<Priority>('normal');
  const [dueOn, setDueOn] = useState('');
  const [supplierId, setSupplierId] = useState('');
  const [amount, setAmount] = useState('');
  const [responsibility, setResponsibility] = useState<Responsibility>('undetermined');
  const [photos, setPhotos] = useState<readonly File[]>([]);
  const context = useInterventionContext(unitId === '' ? null : unitId);
  const limit = context.data?.worksLimit ?? null;
  const amountInvalid = amount.trim() !== '' && parseMinorUnits(amount, limit?.currency ?? 'EUR') === null;

  const required = [title.trim() !== '', unitId !== '' || request !== null, true, natureTermId !== '', description.trim() !== ''];
  const filled = required.filter(Boolean).length;
  const complete = filled === required.length;
  const steps = [
    { id: 'intervention', label: 'Intervention', done: complete },
    { id: 'accord', label: 'Accord du mandant', done: amount.trim() !== '' && !amountInvalid },
    { id: 'photos', label: 'Photos', done: photos.length > 0 },
  ];

  const resume = (picked: Intervention) => {
    setRequest(picked);
    setPicking(false);
    setUnitId(picked.unitId ?? '');
    setNatureTermId(picked.natureTermId);
    setTitle(picked.title);
    setDescription(picked.description);
    setRoom(picked.room ?? '');
    setAvailability(picked.availability ?? '');
    setPriority(picked.priority);
  };
  const forget = () => {
    setRequest(null);
    setUnitId('');
    setNatureTermId('');
    setTitle('');
    setDescription('');
    setRoom('');
    setAvailability('');
    setPriority('normal');
  };

  const unitOptions = (units.data ?? []).map((unit) => ({ value: unit.id, label: unit.label }));
  if (request?.unit && !unitOptions.some((option) => option.value === request.unit?.id)) unitOptions.push({ value: request.unit.id, label: request.unit.reference });
  const locked = request !== null;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Interventions', href: maintenancePaths.interventions }, { label: 'Nouvelle intervention' }]}
        title="Nouvelle intervention"
        subtitle="Une intervention se rattache à un bien sous mandat. Le locataire est prévenu à la planification."
      />
      <nav aria-label="Aller à" className="flex flex-wrap items-center gap-3 text-body">
        <span className="text-fg-subtle">Aller à</span>
        {steps.map((step, index) => (
          <a key={step.id} href={`#${step.id}`} className="inline-flex items-center gap-1.5 text-fg-muted hover:text-fg">
            <span aria-hidden="true" className={`inline-flex size-5 items-center justify-center rounded-full text-[11px] font-semibold ${step.done ? 'bg-action text-on-action' : 'bg-muted text-fg-muted'}`}>
              {step.done ? <Icon icon={Check} size={14} /> : index + 1}
            </span>
            {step.label}
          </a>
        ))}
      </nav>
      <div role="group" aria-label="Remplir plus vite" className="flex flex-wrap items-center gap-2 rounded-lg border border-line bg-surface px-4 py-2.5">
        <span className="text-body-strong text-fg">Remplir plus vite</span>
        <Button variant="secondary" size="sm" onClick={() => { setPicking(true); }}>
          <Icon icon={Inbox} />
          Reprendre une demande du locataire
        </Button>
        <Button variant="secondary" size="sm" onClick={() => { photoInput.current?.click(); }}>
          <Icon icon={Paperclip} />
          Joindre des photos
        </Button>
        {request === null ? null : (
          <span className="flex items-center gap-2 text-caption text-fg-subtle">
            {`Demande ${request.reference} reprise : sujet, bien et description restent ceux du locataire.`}
            <Button variant="ghost" size="sm" onClick={forget}>
              <Icon icon={X} />
              Abandonner la reprise
            </Button>
          </span>
        )}
      </div>
      <form
        noValidate
        className="flex flex-col gap-3.5"
        onSubmit={(event) => {
          event.preventDefault();
          if (!complete || amountInvalid) return;
          void submit({ unitId, natureTermId, title, description, room, availability, priority, dueOn, amount, supplierId, responsibility, photos, request });
        }}
      >
        <div className="grid grid-cols-1 items-start gap-3.5 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
          <Card id="intervention" className="gap-3.5 px-5 py-4">
            <SectionTitle>Intervention</SectionTitle>
            <TextField label="Sujet *" placeholder="Ex. Fuite sous l’évier" maxLength={120} value={title} readOnly={locked} onChange={(event) => { setTitle(event.target.value); }} />
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <Select label="Bien *" placeholder="Choisir un bien" searchable searchPlaceholder="Rechercher un bien" value={unitId} onValueChange={setUnitId} options={unitOptions} disabled={locked} />
              <Select label="Priorité *" placeholder="Choisir une priorité" value={priority} onValueChange={(value) => { setPriority(PRIORITIES.find((candidate) => candidate === value) ?? 'normal'); }} options={priorityOptions} />
              <TextField label="Échéance" type="date" placeholder="AAAA-MM-JJ" value={dueOn} onChange={(event) => { setDueOn(event.target.value); }} />
              <Select label="Intervenant" placeholder={suppliers.isError ? 'Intervenants indisponibles' : 'Aucun'} searchable value={supplierId} onValueChange={setSupplierId} options={[{ value: '', label: 'Aucun' }, ...(suppliers.data ?? []).map((choice) => ({ value: choice.id, label: choice.name }))]} />
            </div>
            <Select label="Nature *" placeholder="Choisir une nature" value={natureTermId} onValueChange={setNatureTermId} options={(natures.data ?? []).map((term) => ({ value: term.id, label: term.label }))} />
            <Textarea label="Description *" placeholder="Décrivez le problème constaté" maxLength={1000} rows={4} value={description} readOnly={locked} onChange={(event) => { setDescription(event.target.value); }} />
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <TextField label="Pièce concernée" placeholder="Ex. Cuisine" maxLength={80} value={room} readOnly={locked} onChange={(event) => { setRoom(event.target.value); }} />
              <TextField label="Disponibilités du locataire" placeholder="Ex. Soirs après 18 h" maxLength={200} value={availability} readOnly={locked} onChange={(event) => { setAvailability(event.target.value); }} />
            </div>
            <p className="text-caption text-fg-subtle">Renseigner l’échéance, le montant estimé ou l’intervenant qualifie l’intervention dès la création.</p>
          </Card>
          <div className="flex min-w-0 flex-col gap-3.5">
            <Card id="accord" className="gap-3.5 px-5 py-4">
              <SectionTitle>Accord du mandant</SectionTitle>
              <TextField
                label="Montant estimé"
                inputMode="decimal"
                placeholder="Ex. 380,00"
                value={amount}
                error={amountInvalid ? 'Indiquez un montant valide.' : undefined}
                hint={limit ? `Au-delà de ${moneyText(limit)}, l’accord du mandant est demandé avant l’intervention.` : undefined}
                onChange={(event) => { setAmount(event.target.value); }}
              />
              <Select label="Responsabilité" placeholder="À déterminer" value={responsibility} onValueChange={(value) => { setResponsibility(RESPONSIBILITIES.find((candidate) => candidate === value) ?? 'undetermined'); }} options={responsibilityOptions} />
              {context.data?.mandant ? <p className="text-caption text-fg-subtle">{`Mandant : ${context.data.mandant.name}`}</p> : null}
              {context.data?.tenants.length ? <p className="text-caption text-fg-subtle">{`Locataire : ${context.data.tenants.map((tenant) => tenant.name).join(', ')}`}</p> : null}
              {context.data?.mandate === null ? <Alert tone="warning">Aucun mandat ne couvre ce bien aujourd’hui.</Alert> : null}
              {context.data?.mandate?.isSuspended ? <Alert tone="warning">Le mandat de ce bien est suspendu.</Alert> : null}
            </Card>
            <Card id="photos" className="gap-3.5 px-5 py-4">
              <SectionTitle>Photos</SectionTitle>
              <PhotosDrop photos={photos} onChange={setPhotos} inputRef={photoInput} />
            </Card>
          </div>
        </div>
        {failure ? <Alert tone="danger" title="Intervention non enregistrée">{failure}</Alert> : null}
        <div className="sticky bottom-0 z-10 flex flex-wrap items-center gap-3 rounded-lg border border-line bg-surface px-4 py-3">
          <ProgressBar value={Math.round((filled * 100) / required.length)} label="Champs obligatoires remplis" className="w-32" />
          <span role="status" className="text-caption text-fg-subtle">{requiredFieldsLabel(filled, required.length)}</span>
          <span className="ml-auto flex flex-wrap gap-2">
            <Button variant="ghost" onClick={() => { push(maintenancePaths.interventions); }}>Annuler</Button>
            <Button type="submit" loading={submitting} disabled={!complete || amountInvalid}>Créer l’intervention</Button>
          </span>
        </div>
      </form>
      <TenantRequestDialog open={picking} onClose={() => { setPicking(false); }} onPick={resume} />
    </>
  );
}
