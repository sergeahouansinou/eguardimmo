'use client';

import { Button, Card, CardTitle, ConfirmDialog, RadioGroup, Select, Textarea, TextField } from '@eguardimmo/ui';
import { useState } from 'react';
import { useLeases } from '../baux/hooks';
import { useCourriers, useCreateCourrier, useMarkCourrierSent, useTemplates, useUpdateCourrier } from './hooks';
import { CourrierVariablesCard } from './CourrierVariablesCard';
import { FormattedText } from './FormattedText';
import { amountEntryNotice, defaultVariables, variableOverrides } from './courrierVariables';
import type { CourrierVariables } from './courrierVariables';
import { activeLeaseOf, templateValues } from './fields';
import { courriersPaths } from './paths';
import { CHANNELS, channelLabel, courrierInputSchema, renderTemplate } from './schemas';
import type { Channel, Courrier, Template } from './schemas';
import { useTenants, useUnits } from '../locataires/hooks';
import { LinkButton, ListLoading, LoadError, NotFoundPanel, PageHeader, errorMessage, noticeAfterNavigation, useGestionNavigation, useNotify } from '../locataires/kit';
import { links } from '../locataires/kit/links';
import { useZodForm } from '../locataires/kit/useZodForm';
import { tenantNameOf, unitFullLabel } from '../locataires/schemas';
import type { Tenant, Unit } from '../locataires/schemas';
import type { Lease } from '../baux/schemas';

const asChannel = (value: string): Channel => CHANNELS.find((entry) => entry === value) ?? 'email';

export function CourrierFormPage({ id }: { id?: string }) {
  const { search } = useGestionNavigation();
  const courriers = useCourriers();
  const tenants = useTenants();
  const units = useUnits();
  const leases = useLeases();
  const templates = useTemplates();
  const title = id === undefined ? 'Nouveau courrier' : 'Modifier le courrier';
  const crumbs = [{ label: 'Accueil', href: links.home }, { label: 'Documents', href: courriersPaths.documents }, { label: 'Courriers', href: courriersPaths.courriers }, { label: title }];

  if (tenants.isError || units.isError || leases.isError || templates.isError || (id !== undefined && courriers.isError)) {
    return (<><PageHeader crumbs={crumbs} title={title} /><LoadError title="Le formulaire n’a pas pu être chargé" /></>);
  }
  if (!tenants.data || !units.data || !leases.data || !templates.data || (id !== undefined && !courriers.data)) {
    return (<><PageHeader crumbs={crumbs} title={title} /><ListLoading label="Chargement du formulaire" /></>);
  }
  const courrier = id === undefined ? undefined : courriers.data?.find((item) => item.id === id);
  if (id !== undefined && !courrier) {
    return (
      <>
        <PageHeader crumbs={[...crumbs.slice(0, 3), { label: 'Introuvable' }]} title="Courrier introuvable" />
        <NotFoundPanel title="Courrier introuvable" description="Il a peut-être été supprimé ou le lien est incorrect." backHref={courriersPaths.courriers} backLabel="Retour aux courriers" />
      </>
    );
  }
  if (courrier?.status === 'envoye') {
    return (
      <>
        <PageHeader
          crumbs={crumbs}
          title={courrier.subject}
          subtitle="Un courrier envoyé ne peut plus être modifié. Créez un courrier similaire depuis la liste."
          actions={<LinkButton href={courriersPaths.courrier(courrier.id)}>Voir le courrier</LinkButton>}
        />
      </>
    );
  }
  return (
    <CourrierForm
      courrier={courrier}
      tenants={tenants.data.filter((tenant) => tenant.status !== 'archive')}
      units={units.data}
      leases={leases.data}
      templates={templates.data.filter((template) => !template.archived && !template.draft)}
      presetTemplate={search.get('modele') ?? ''}
      presetTenant={search.get('locataire') ?? ''}
      presetUnit={search.get('bien') ?? ''}
    />
  );
}

function CourrierForm({
  courrier,
  tenants,
  units,
  leases,
  templates,
  presetTemplate,
  presetTenant,
  presetUnit,
}: {
  courrier?: Courrier;
  tenants: Tenant[];
  units: Unit[];
  leases: Lease[];
  templates: Template[];
  presetTemplate: string;
  presetTenant: string;
  presetUnit: string;
}) {
  const { push } = useGestionNavigation();
  const notify = useNotify();
  const create = useCreateCourrier();
  const update = useUpdateCourrier(courrier?.id ?? '');
  const send = useMarkCourrierSent();
  const editing = courrier !== undefined;
  const pending = create.isPending || update.isPending || send.isPending;

  const leaseOf = (tenantId: string, chosenUnit?: string) =>
    chosenUnit
      ? leases.find((entry) => entry.tenantIds.includes(tenantId) && entry.unitId === chosenUnit && (entry.status === 'en_cours' || entry.status === 'preavis'))
      : activeLeaseOf(leases, tenantId);

  const compose = (templateId: string, tenantId: string, unitHint: string, chosenUnit?: string, variables?: CourrierVariables) => {
    const template = templates.find((entry) => entry.id === templateId);
    const tenant = tenants.find((entry) => entry.id === tenantId);
    const lease = leaseOf(tenantId, chosenUnit);
    const unitId = chosenUnit ?? lease?.unitId ?? tenant?.unitId ?? unitHint;
    const unit = units.find((entry) => entry.id === unitId);
    const defaults = defaultVariables(lease);
    if (!template) return { subject: '', body: '', unitId, defaults };
    const values = { ...templateValues({ tenant, unit, lease }), ...variableOverrides(variables ?? defaults, lease) };
    return { subject: renderTemplate(template.subject, values), body: renderTemplate(template.body, values), unitId, defaults };
  };

  const startTemplate = templates.some((entry) => entry.id === presetTemplate) ? presetTemplate : '';
  const startTenant = tenants.some((entry) => entry.id === presetTenant) ? presetTenant : '';
  const start = compose(startTemplate, startTenant, presetUnit);
  const form = useZodForm(
    courrierInputSchema,
    courrier
      ? { templateId: courrier.templateId ?? '', tenantId: courrier.tenantId, unitId: courrier.unitId ?? '', channel: courrier.channel, subject: courrier.subject, body: courrier.body }
      : { templateId: startTemplate, tenantId: startTenant, channel: templates.find((entry) => entry.id === startTemplate)?.suggestRegistered ? 'lrar' : 'email', subject: start.subject, body: start.body, unitId: start.unitId },
  );

  const [variables, setVariables] = useState<CourrierVariables>(() => (courrier ? compose(courrier.templateId ?? '', courrier.tenantId, '', courrier.unitId ?? undefined).defaults : start.defaults));
  const [bodyEdited, setBodyEdited] = useState(editing);
  const [stale, setStale] = useState(false);
  const [reinserting, setReinserting] = useState(false);

  const recompose = (templateId: string, tenantId: string, chosenUnit?: string) => {
    const next = compose(templateId, tenantId, '', chosenUnit);
    form.setValue('subject', next.subject);
    form.setValue('body', next.body);
    form.setValue('unitId', next.unitId);
    setVariables(next.defaults);
    setBodyEdited(false);
    setStale(false);
  };

  const renderWith = (next: CourrierVariables) => {
    const rendered = compose(form.values.templateId, form.values.tenantId, form.values.unitId, form.values.unitId === '' ? undefined : form.values.unitId, next);
    form.setValue('subject', rendered.subject);
    form.setValue('body', rendered.body);
  };

  const changeVariables = (next: CourrierVariables) => {
    setVariables(next);
    if (form.values.templateId === '') return;
    if (bodyEdited) setStale(true);
    else renderWith(next);
  };

  const reinsertVariables = () => {
    setReinserting(false);
    renderWith(variables);
    setBodyEdited(false);
    setStale(false);
  };

  const save = async (status: 'brouillon' | 'genere' | 'envoye') => {
    const values = form.submit();
    if (!values) return;
    try {
      const saved = courrier ? await update.mutateAsync(values) : await create.mutateAsync({ input: values, status: status === 'brouillon' ? 'brouillon' : 'genere' });
      if (status === 'envoye') {
        try {
          await send.mutateAsync(saved.id);
        } catch (error) {
          notify({ tone: 'danger', title: 'Courrier enregistré, envoi impossible', description: errorMessage(error) });
          push(courriersPaths.courrier(saved.id));
          return;
        }
      }
      const done = status === 'envoye' ? 'Courrier envoyé' : courrier ? 'Courrier modifié' : status === 'brouillon' ? 'Brouillon enregistré' : 'Courrier généré';
      noticeAfterNavigation({ title: done, description: saved.reference });
      push(courriersPaths.courrier(saved.id));
    } catch (error) {
      notify({ tone: 'danger', title: 'Enregistrement impossible', description: errorMessage(error) });
    }
  };

  const tenant = tenants.find((entry) => entry.id === form.values.tenantId);
  const selectedLease = leaseOf(form.values.tenantId, form.values.unitId === '' ? undefined : form.values.unitId);

  return (
    <form noValidate className="flex flex-col gap-3" onSubmit={(event) => { event.preventDefault(); void save('genere'); }}>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, { label: 'Documents', href: courriersPaths.documents }, { label: 'Courriers', href: courriersPaths.courriers }, { label: editing ? 'Modifier le courrier' : 'Nouveau courrier' }]}
        title={editing ? 'Modifier le courrier' : 'Nouveau courrier'}
        subtitle="Choisissez un modèle et un destinataire, les champs sont remplis automatiquement."
      />
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,3fr)_minmax(0,2fr)]">
        <div className="flex min-w-0 flex-col gap-3">
          <Card className="gap-3" role="group" aria-labelledby="cf-qui">
            <CardTitle as="h2" id="cf-qui">Modèle et destinataire</CardTitle>
            <Select
              label="Modèle"
              placeholder="Choisir un modèle (facultatif)"
              value={form.values.templateId}
              onValueChange={(value) => {
                form.setValue('templateId', value);
                form.setValue('channel', templates.find((entry) => entry.id === value)?.suggestRegistered ? 'lrar' : form.values.channel);
                recompose(value, form.values.tenantId);
              }}
              options={templates.map((template) => ({ value: template.id, label: template.name }))}
            />
            <Select
              label="Destinataire *"
              placeholder="Choisir un locataire"
              searchable
              value={form.values.tenantId}
              error={form.error('tenantId')}
              onValueChange={(value) => { form.setValue('tenantId', value); form.touch('tenantId'); recompose(form.values.templateId, value); }}
              options={tenants.map((entry) => ({ value: entry.id, label: tenantNameOf(entry) }))}
            />
            <Select
              label="Bien"
              placeholder="Choisir un bien"
              searchable
              value={form.values.unitId}
              onValueChange={(value) => { form.setValue('unitId', value); if (form.values.templateId !== '') recompose(form.values.templateId, form.values.tenantId, value); }}
              options={units.map((entry) => ({ value: entry.id, label: unitFullLabel(entry) }))}
            />
            <RadioGroup
              label="Mode d’envoi"
              value={form.values.channel}
              onValueChange={(value) => { form.setValue('channel', asChannel(value)); }}
              options={CHANNELS.map((entry) => ({ value: entry, label: channelLabel[entry] }))}
            />
          </Card>
          <CourrierVariablesCard variables={variables} stale={stale} amountNotice={amountEntryNotice(selectedLease)} onChange={changeVariables} onReinsert={() => { setReinserting(true); }} />
          <Card className="gap-3" role="group" aria-labelledby="cf-contenu">
            <CardTitle as="h2" id="cf-contenu">Contenu</CardTitle>
            <TextField
              label="Objet *"
              placeholder="Ex. Relance, loyer de novembre impayé"
              value={form.values.subject}
              error={form.error('subject')}
              onChange={(event) => { form.setValue('subject', event.target.value); }}
              onBlur={() => { form.touch('subject'); }}
            />
            <Textarea
              label="Message *"
              placeholder="Rédigez votre courrier ou choisissez un modèle"
              rows={12}
              value={form.values.body}
              error={form.error('body')}
              onChange={(event) => { form.setValue('body', event.target.value); setBodyEdited(true); }}
              onBlur={() => { form.touch('body'); }}
            />
          </Card>
        </div>
        <aside className="flex min-w-0 flex-col gap-3">
          <Card className="gap-2" role="group" aria-labelledby="cf-apercu">
            <CardTitle as="h2" id="cf-apercu">Aperçu</CardTitle>
            <p className="text-caption text-fg-subtle">{tenant ? `À l’attention de ${tenantNameOf(tenant)}` : 'Aucun destinataire choisi'}</p>
            <b className="text-body-strong text-fg">{form.values.subject === '' ? 'Objet du courrier' : form.values.subject}</b>
            <p className="text-body whitespace-pre-wrap text-fg-muted">{form.values.body === '' ? 'Le contenu apparaît ici au fil de la saisie.' : <FormattedText text={form.values.body} />}</p>
          </Card>
        </aside>
      </div>
      <div className="flex flex-wrap justify-end gap-2">
        <Button variant="ghost" onClick={() => { push(courriersPaths.courriers); }}>Annuler</Button>
        {editing ? null : <Button variant="secondary" loading={pending} onClick={() => { void save('brouillon'); }}>Enregistrer en brouillon</Button>}
        <Button type="submit" variant={editing ? 'primary' : 'secondary'} loading={pending}>{editing ? 'Enregistrer les modifications' : 'Générer le courrier'}</Button>
        <Button loading={pending} onClick={() => { void save('envoye'); }}>Envoyer le courrier</Button>
      </div>
      <ConfirmDialog
        open={reinserting}
        onOpenChange={setReinserting}
        title="Réinsérer les variables ?"
        description="Le message est regénéré depuis le modèle avec le montant et la date limite saisis. Vos modifications manuelles seront remplacées."
        confirmLabel="Réinsérer les variables"
        tone="danger"
        onConfirm={reinsertVariables}
      />
    </form>
  );
}
