'use client';

import { Alert, Button } from '@eguardimmo/ui';
import { useState } from 'react';
import type { ComponentType, ReactNode, SubmitEventHandler } from 'react';
import { LegalApiError } from './api/legalErrors';
import { LegalIdentityFields } from './LegalIdentityFields';
import { LegalLogoSection } from './LegalLogoSection';
import { emptyDraft, legalFormSchema, toDraft } from './form';
import { useLegalIdentity, useLegalPermissions, useSaveLegalIdentity } from './hooks';
import type { LegalIdentityState } from './model';
import { ListLoading, LoadError, PageHeader, errorMessage, useNotify } from '../../locataires/kit';
import { useZodForm } from '../../locataires/kit/useZodForm';
import { links } from '../../locataires/kit/links';

export interface LegalFrameProps {
  subtitle: string;
  children: ReactNode;
  onSubmit?: SubmitEventHandler<HTMLFormElement>;
  onCancel?: () => void;
  dirty?: boolean;
  saving?: boolean;
  formError?: string | null;
  loaded?: boolean;
}

export type LegalFrame = ComponentType<LegalFrameProps>;

const SUBTITLE = 'Identité, adresse et carte professionnelle, reprises sur les factures et les comptes rendus.';

function DefaultFrame({ subtitle, children, onSubmit, onCancel, saving = false, formError, loaded = false }: LegalFrameProps) {
  const content = (
    <>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, { label: 'Réglages' }]}
        title="Réglages"
        subtitle={subtitle}
        {...(onSubmit === undefined
          ? {}
          : {
              actions: (
                <>
                  <Button variant="ghost" disabled={saving} onClick={onCancel}>Annuler les modifications</Button>
                  <Button type="submit" loading={saving}>Enregistrer</Button>
                </>
              ),
            })}
      />
      {formError ? <Alert tone="danger" title="Enregistrement impossible">{formError}</Alert> : null}
      {children}
    </>
  );
  if (!loaded) return <div className="flex min-w-0 flex-col gap-3">{content}</div>;
  return (
    <form noValidate aria-label="Identité légale" className="flex min-w-0 flex-col gap-3" onSubmit={onSubmit}>
      {content}
    </form>
  );
}

export function LegalIdentityPage({ Frame = DefaultFrame }: { Frame?: LegalFrame }) {
  const query = useLegalIdentity();
  if (query.data) return <LegalIdentityForm key={JSON.stringify(query.data.identity)} state={query.data} Frame={Frame} />;
  return (
    <Frame subtitle={SUBTITLE}>
      {query.isError ? <LoadError title={query.error?.message ?? 'L’identité légale n’a pas pu être chargée'} /> : <ListLoading label="Chargement de l’identité légale" />}
    </Frame>
  );
}

function LegalIdentityForm({ state, Frame }: { state: LegalIdentityState; Frame: LegalFrame }) {
  const permissions = useLegalPermissions();
  const save = useSaveLegalIdentity();
  const notify = useNotify();
  const initial = state.identity ? toDraft(state.identity) : emptyDraft(state.country);
  const form = useZodForm(legalFormSchema(state.currency), initial);
  const [failure, setFailure] = useState<string | null>(null);
  const readOnly = !permissions.edit;

  const submit = async () => {
    setFailure(null);
    const values = form.submit();
    if (!values) return;
    try {
      await save.mutateAsync(values);
      notify({ title: 'Identité légale enregistrée', description: 'Elle sera reprise sur les prochains documents émis.' });
    } catch (error) {
      setFailure(error instanceof LegalApiError ? error.message : errorMessage(error));
    }
  };

  return (
    <Frame
      loaded
      subtitle={SUBTITLE}
      {...(readOnly
        ? {}
        : {
            dirty: JSON.stringify(form.values) !== JSON.stringify(initial),
            saving: save.isPending,
            formError: failure,
            onSubmit: (event) => {
              event.preventDefault();
              void submit();
            },
            onCancel: () => {
              form.reset(initial);
              setFailure(null);
            },
          })}
    >
      {state.identity === null ? (
        <Alert tone="warning" title="Identité légale non renseignée">
          Elle est nécessaire pour émettre des factures : complétez le siège de l’agence puis enregistrez.
        </Alert>
      ) : null}
      {readOnly ? (
        <Alert tone="info" title="Lecture seule">
          Seuls le titulaire et les administrateurs peuvent modifier l’identité légale.
        </Alert>
      ) : null}
      <div className="grid min-w-0 items-start gap-3 xl:grid-cols-[minmax(0,1fr)_300px]">
        <div className="flex min-w-0 flex-col gap-3">
          <LegalIdentityFields form={form} currency={state.currency} readOnly={readOnly} />
        </div>
        <aside className="flex min-w-0 flex-col gap-3">
          <LegalLogoSection logoUrl={state.logoUrl} organizationName={state.identity?.legalName ?? 'l’agence'} />
        </aside>
      </div>
    </Frame>
  );
}
