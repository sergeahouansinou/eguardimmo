"use client";

import { zodResolver } from "@hookform/resolvers/zod";
import { Alert, Button, PageHeader, RadioGroup, Select, Switch, TextField, useToast } from "@eguardimmo/ui";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Controller, useForm, useWatch } from "react-hook-form";
import { FieldRow, FormSection } from "@/components/ui/FormSection";
import { agenceRoutes } from "@/espace/routes";
import { FileDrop } from "@/features/kit/FileDrop";
import { MandatesApiError, NO_ORGANIZATION_MESSAGE } from "../api/apiErrors";
import { createTransport } from "../api/apiTransport";
import { useReporting } from "../api/reportingQueries";
import { MANDANT_TYPE_LABELS } from "../labels";
import { MANDATE_FILE_RULES } from "../mandateFiles";
import { portefeuilleKeys } from "../queries";
import { FormStepper, StepAnchor } from "../shared/FormStepper";
import type { FormStep } from "../shared/FormStepper";
import { RequiredFieldsCount } from "../shared/RequiredFieldsCount";
import { WriteForbidden } from "../shared/WriteForbidden";
import { COUNTRY_OPTIONS, DUPLICATE_PARTY_CODE, DUPLICATE_PARTY_MESSAGE, MANDANT_CREATION_DEFAULTS, MANDANT_KINDS, createParty, mandantCreationSchema, saveFollowUps } from "./mandantCreation";
import type { FollowUpFailure, MandantCreationValues } from "./mandantCreation";
import { InviteOwnerDialog } from "./ownerAccess/InviteOwnerDialog";

const TYPE_OPTIONS = MANDANT_KINDS.map((value) => ({ value, label: MANDANT_TYPE_LABELS[value] }));
const FOLLOW_UP_LABELS = { iban: "Compte de reversement non enregistré", piece: "Pièce d'identité non enregistrée" } as const;

interface Saved {
  id: string;
  name: string;
  input: MandantCreationValues;
  next: string;
  failures: FollowUpFailure[];
}

export function MandantFormApiPage() {
  const { canWrite } = useReporting();
  if (!canWrite) return <WriteForbidden title="Nouveau mandant" backHref={agenceRoutes.mandants} backLabel="Retour aux mandants" />;
  return <MandantForm />;
}

function MandantForm() {
  const router = useRouter();
  const toast = useToast();
  const queryClient = useQueryClient();
  const { client, organizationId } = useReporting();
  const [identityFile, setIdentityFile] = useState<File | null>(null);
  const [saved, setSaved] = useState<Saved>();
  const [inviting, setInviting] = useState(false);
  const [duplicate, setDuplicate] = useState<{ values: MandantCreationValues; createMandate: boolean }>();
  const { register, control, handleSubmit, formState: { errors } } = useForm<MandantCreationValues>({ resolver: zodResolver(mandantCreationSchema), defaultValues: MANDANT_CREATION_DEFAULTS });
  const values = useWatch({ control });

  const create = useMutation({
    mutationFn: async ({ input, createMandate, allowDuplicate }: { input: MandantCreationValues; createMandate: boolean; allowDuplicate: boolean }) => {
      if (!client) throw new MandatesApiError("no_organization", NO_ORGANIZATION_MESSAGE);
      const transport = createTransport(client, organizationId);
      const party = await createParty(transport, input, allowDuplicate);
      const failures = await saveFollowUps(transport, party.id, input, identityFile);
      return { ...party, input, failures, next: createMandate ? `${agenceRoutes.mandatNew}?mandant=${party.id}` : `${agenceRoutes.contacts}/${party.id}` };
    },
    onSuccess: async (result, { input }) => {
      await queryClient.invalidateQueries({ queryKey: portefeuilleKeys.all });
      toast.show({ title: "Mandant enregistré", description: result.name });
      setSaved(result);
      if (input.invite) setInviting(true);
      else if (result.failures.length === 0) router.push(result.next);
    },
    onError: (error, { input, createMandate }) => {
      if (error instanceof MandatesApiError && error.code === DUPLICATE_PARTY_CODE) setDuplicate({ values: input, createMandate });
    },
  });

  const retry = useMutation({
    mutationFn: async (current: Saved) => {
      if (!client) throw new MandatesApiError("no_organization", NO_ORGANIZATION_MESSAGE);
      const failures = await saveFollowUps(createTransport(client, organizationId), current.id, current.input, identityFile, current.failures.map((item) => item.what));
      return { ...current, failures };
    },
    onSuccess: async (result) => {
      await queryClient.invalidateQueries({ queryKey: portefeuilleKeys.all });
      setSaved(result);
      if (result.failures.length === 0) router.push(result.next);
    },
  });

  const save = (createMandate: boolean) =>
    handleSubmit((input) => {
      setDuplicate(undefined);
      create.mutate({ input, createMandate, allowDuplicate: false });
    });

  const filled = (text: string | undefined) => (text ?? "").trim() !== "";
  const type = values.type ?? "particulier";
  const identity = type === "particulier" ? [filled(values.firstName), filled(values.lastName)] : [filled(values.companyName)];
  const account = [filled(values.accountHolder), filled(values.iban)];
  const required = [...identity, filled(values.email), ...account];
  const steps: FormStep[] = [
    { id: "type", label: "Type de mandant", done: true },
    { id: "identite", label: "Identité", done: identity.every(Boolean) },
    { id: "coordonnees", label: "Coordonnées", done: filled(values.email) },
    { id: "compte", label: "Compte de reversement", done: account.every(Boolean) },
    { id: "espace", label: "Espace propriétaire" },
    { id: "pieces", label: "Pièces" },
    { id: "apres", label: "Après l'enregistrement" },
  ];
  const failure = create.error && !duplicate ? create.error.message : null;
  const field = (name: "firstName" | "lastName" | "companyName" | "profession" | "birthDate" | "email" | "mobile" | "address" | "postalCode" | "city" | "accountHolder" | "iban") => ({
    ...register(name),
    ...(errors[name]?.message ? { error: errors[name].message } : {}),
  });

  return (
    <>
      <form onSubmit={(event) => { void save(false)(event); }} noValidate className="flex flex-col gap-3">
        <PageHeader
          Link={Link}
          breadcrumb={[{ label: "Mandants", href: agenceRoutes.mandants }, { label: "Nouveau mandant" }]}
          title="Nouveau mandant"
          subtitle="Le propriétaire qui vous confie ses biens. Le mandat se crée ensuite, avec ses honoraires."
        />
        {failure ? <Alert tone="danger" title="Enregistrement impossible">{failure}</Alert> : null}
        {duplicate ? (
          <Alert tone="warning" title="Contact peut-être déjà enregistré">
            <span className="flex flex-wrap items-center gap-2">
              {DUPLICATE_PARTY_MESSAGE}
              <Button variant="secondary" size="sm" onClick={() => { setDuplicate(undefined); create.mutate({ input: duplicate.values, createMandate: duplicate.createMandate, allowDuplicate: true }); }}>
                Créer quand même
              </Button>
            </span>
          </Alert>
        ) : null}
        {saved && saved.failures.length > 0 ? (
          <Alert tone="warning" title={`La fiche de ${saved.name} est créée, mais tout n'a pas été enregistré`}>
            <span className="flex flex-col items-start gap-1">
              {saved.failures.map((item) => (
                <span key={item.what}>{`${FOLLOW_UP_LABELS[item.what]} : ${item.message}`}</span>
              ))}
              <span className="flex flex-wrap items-center gap-2">
                <Button variant="secondary" size="sm" loading={retry.isPending} onClick={() => { retry.mutate(saved); }}>
                  Réessayer
                </Button>
                <Button variant="link" size="sm" asChild>
                  <Link href={`${agenceRoutes.contacts}/${saved.id}`}>Ouvrir la fiche contact</Link>
                </Button>
                {saved.failures.some((item) => item.securityLink) ? (
                  <Button variant="link" size="sm" asChild>
                    <Link href={agenceRoutes.compteSecurite} target="_blank">Ouvrir Connexion et sécurité</Link>
                  </Button>
                ) : null}
                <Button variant="link" size="sm" asChild>
                  <Link href={`${agenceRoutes.mandatNew}?mandant=${saved.id}`}>Créer le mandat</Link>
                </Button>
              </span>
            </span>
          </Alert>
        ) : null}
        <FormStepper steps={steps} />

        <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
          <div className="flex min-w-0 flex-col gap-3">
            <StepAnchor id="type">
              <FormSection title="Type de mandant">
                <Controller control={control} name="type" render={({ field: radio }) => <RadioGroup label="Type de mandant" options={TYPE_OPTIONS} value={radio.value} onValueChange={radio.onChange} {...(errors.type?.message ? { error: errors.type.message } : {})} />} />
              </FormSection>
            </StepAnchor>
            <StepAnchor id="identite">
              <FormSection title="Identité">
                {type === "particulier" ? (
                  <>
                    <FieldRow>
                      <TextField label="Prénom *" placeholder="Claire" {...field("firstName")} />
                      <TextField label="Nom *" placeholder="Vasseur" {...field("lastName")} />
                    </FieldRow>
                    <FieldRow>
                      <TextField label="Profession" placeholder="Médecin" {...field("profession")} />
                      <TextField label="Date de naissance" type="date" placeholder="14/05/1971" {...field("birthDate")} />
                    </FieldRow>
                  </>
                ) : (
                  <TextField label="Dénomination *" placeholder={type === "societe" ? "SCI Les Mimosas" : "Indivision Vasseur"} {...field("companyName")} />
                )}
              </FormSection>
            </StepAnchor>
            <StepAnchor id="coordonnees">
              <FormSection title="Coordonnées">
                <FieldRow>
                  <TextField label="E-mail *" type="email" placeholder="claire.vasseur@example.com" {...field("email")} />
                  <TextField label="Mobile" type="tel" placeholder="06 12 34 56 78" {...field("mobile")} />
                </FieldRow>
                <TextField label="Adresse" placeholder="18 rue de la Paix" {...field("address")} />
                <FieldRow>
                  <TextField label="Code postal" placeholder="69002" {...field("postalCode")} />
                  <TextField label="Ville" placeholder="Lyon" {...field("city")} />
                </FieldRow>
                <Controller control={control} name="country" render={({ field: country }) => <Select label="Pays" placeholder="Choisir un pays, ex. : France" options={COUNTRY_OPTIONS} value={country.value} onValueChange={country.onChange} searchable searchPlaceholder="Rechercher un pays" />} />
              </FormSection>
            </StepAnchor>
            <StepAnchor id="compte">
              <FormSection title="Compte de reversement">
                <TextField label="Titulaire du compte *" placeholder="Claire Vasseur" {...field("accountHolder")} />
                <TextField label="IBAN *" placeholder="FR76 3000 6000 0112 3456 7890 189" autoComplete="off" hint="Masqué après l'enregistrement. Les virements ne partent que vers ce compte." {...field("iban")} />
              </FormSection>
            </StepAnchor>
          </div>
          <aside className="flex min-w-0 flex-col gap-3">
            <StepAnchor id="espace">
              <FormSection title="Espace propriétaire">
                <Controller control={control} name="invite" render={({ field: toggle }) => <Switch label="Inviter le mandant par e-mail" checked={toggle.value} onCheckedChange={toggle.onChange} />} />
                <p className="text-caption text-fg-subtle">Il ne verra que ses propres biens, ses loyers et ses reversements. L&apos;invitation se confirme après l&apos;enregistrement.</p>
              </FormSection>
            </StepAnchor>
            <StepAnchor id="pieces">
              <FormSection title="Pièces">
                <FileDrop title="Joindre une pièce d'identité" hint="PDF ou image, 10 Mo au maximum" rules={MANDATE_FILE_RULES} file={identityFile} onFileChange={setIdentityFile} browseLabel="Choisir un fichier" />
              </FormSection>
            </StepAnchor>
            <StepAnchor id="apres">
              <FormSection title="Après l'enregistrement">
                <Alert tone="info">Aucun encaissement n&apos;est possible avant la signature d&apos;un mandat.</Alert>
              </FormSection>
            </StepAnchor>
          </aside>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-2">
          <RequiredFieldsCount fields={required} />
          <div className="flex flex-wrap justify-end gap-2">
            <Button variant="ghost" asChild>
              <Link href={agenceRoutes.mandants}>Annuler</Link>
            </Button>
            <Button type="submit" variant="secondary" loading={create.isPending} disabled={saved !== undefined}>
              Enregistrer le mandant
            </Button>
            <Button disabled={saved !== undefined} loading={create.isPending} onClick={(event) => { void save(true)(event); }}>
              Enregistrer et créer le mandat
            </Button>
          </div>
        </div>
      </form>

      {saved ? (
        <InviteOwnerDialog
          open={inviting}
          onOpenChange={(open) => {
            setInviting(open);
            if (!open && saved.failures.length === 0) router.push(saved.next);
          }}
          partyId={saved.id}
          mandantName={saved.name}
          mandantKind={saved.input.type === "particulier" ? "particulier" : "societe"}
        />
      ) : null}
    </>
  );
}
