"use client";

import { ProfilesCard, useAccountIdentity } from "@eguardimmo/shell";
import { Alert, Avatar, Button, Card, CardTitle, Select, Skeleton, TextField } from "@eguardimmo/ui";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import Link from "next/link";
import { useState } from "react";
import { Controller } from "react-hook-form";
import { SectionCard } from "@/components/ui/SectionCard";
import { agenceRoutes } from "@/espace/routes";
import { useSchemaForm } from "@/features/kit/form";
import { useNotify } from "@/features/kit/notify";
import { SettingsPage } from "@/features/kit/SettingsPage";
import { StaticRow } from "@/features/reglages/SettingRow";
import { CIVILITY_OPTIONS, ROLE_LABELS, fetchTimezone, profileFormSchema, saveProfile, toFormValues } from "./profileApi";
import type { OrgMember, ProfileFormValues } from "./profileApi";
import { formatDay, teamKey, useAccountSession, useOrgMembers } from "./session";

const SUBTITLE = "Vos informations personnelles au sein de l’agence.";

function Contact() {
  const { client, organizationId } = useAccountSession();
  const identity = useAccountIdentity(client);
  const timezone = useQuery({ queryKey: [...teamKey(organizationId), "fuseau"], queryFn: () => fetchTimezone(client, organizationId) });
  const unknown = (failed: boolean) => (failed ? "Non vérifiable pour le moment" : "Chargement…");
  return (
    <>
      <SectionCard title="Coordonnées">
        <StaticRow title="Téléphone mobile">{identity.data === undefined ? unknown(identity.isError) : (identity.data.phone ?? "Non renseigné")}</StaticRow>
        <StaticRow title="E-mail" hint="Se modifie dans Sécurité">
          {identity.data === undefined ? (
            unknown(identity.isError)
          ) : (
            <>
              <span className="[overflow-wrap:anywhere]">{identity.data.email}</span>
              <Link href={agenceRoutes.compteSecurite} className="text-action underline">
                Sécurité
              </Link>
            </>
          )}
        </StaticRow>
      </SectionCard>
      <SectionCard title="Préférences">
        <StaticRow title="Langue">Français</StaticRow>
        <StaticRow title="Fuseau horaire" hint="Celui de l’agence">
          {timezone.data ?? unknown(timezone.isError)}
        </StaticRow>
      </SectionCard>
    </>
  );
}

function Aside({ member }: { member: OrgMember }) {
  const { client } = useAccountSession();
  return (
    <aside className="flex min-w-0 flex-col gap-3">
      <Card role="region" aria-labelledby="profil-photo" className="items-center gap-2 p-4">
        <CardTitle as="h2" id="profil-photo">
          Photo
        </CardTitle>
        <Avatar size="md" initials={`${member.first_name.slice(0, 1)}${member.last_name.slice(0, 1)}`} />
        <p className="text-caption text-fg-subtle">Initiales affichées par défaut</p>
      </Card>
      <Card role="region" aria-labelledby="profil-role" className="gap-2 p-4">
        <CardTitle as="h2" id="profil-role">
          Rôle
        </CardTitle>
        <div className="flex flex-col">
          <StaticRow title="Rôle">{ROLE_LABELS[member.role]}</StaticRow>
          <StaticRow title="Portefeuille">Tous les mandants</StaticRow>
          <StaticRow title="Depuis le">{member.joined_at === null ? "—" : formatDay(member.joined_at)}</StaticRow>
        </div>
        <Link href="/equipe/roles" className="inline-flex min-h-6 items-center self-start text-body font-medium text-action-on-subtle underline">
          Rôles et droits
        </Link>
      </Card>
      <ProfilesCard client={client} />
    </aside>
  );
}

function ProfileForm({ member }: { member: OrgMember }) {
  const { client, organizationId } = useAccountSession();
  const queryClient = useQueryClient();
  const notify = useNotify();
  const form = useSchemaForm<ProfileFormValues, ProfileFormValues>(profileFormSchema, toFormValues(member));
  const [formError, setFormError] = useState<string | null>(null);
  const { errors, isDirty, isSubmitting } = form.formState;

  const submit = form.handleSubmit(async (values) => {
    setFormError(null);
    try {
      await saveProfile(client, organizationId, values);
      form.reset(values);
      await queryClient.invalidateQueries({ queryKey: teamKey(organizationId) });
      notify.success("Profil enregistré");
    } catch {
      setFormError("L’enregistrement a échoué. Réessayez.");
    }
  });

  return (
    <SettingsPage
      currentHref={agenceRoutes.compte}
      subtitle={SUBTITLE}
      dirty={isDirty}
      saving={isSubmitting}
      formError={formError}
      onSubmit={(event) => {
        void submit(event);
      }}
      onCancel={() => {
        form.reset();
        setFormError(null);
      }}
    >
      <div className="grid min-w-0 items-start gap-3 xl:grid-cols-[minmax(0,1fr)_300px]">
        <div className="flex min-w-0 flex-col gap-3">
          <SectionCard title="Identité">
            <div className="grid min-w-0 gap-3 sm:grid-cols-2">
              <Controller control={form.control} name="civility" render={({ field }) => <Select label="Civilité" placeholder="Choisir" options={CIVILITY_OPTIONS} value={field.value} onValueChange={field.onChange} />} />
              <TextField label="Fonction" placeholder="Ex. : Gérante" error={errors.jobTitle?.message} {...form.register("jobTitle")} />
              <TextField label="Prénom *" placeholder="Ex. : Sophie" autoComplete="given-name" error={errors.firstName?.message} {...form.register("firstName")} />
              <TextField label="Nom *" placeholder="Ex. : Delmas" autoComplete="family-name" error={errors.lastName?.message} {...form.register("lastName")} />
            </div>
          </SectionCard>
          <Contact />
        </div>
        <Aside member={member} />
      </div>
    </SettingsPage>
  );
}

export function ProfileApiPage() {
  const query = useOrgMembers();
  const member = query.data?.data.find((candidate) => candidate.self);
  if (member) return <ProfileForm member={member} />;
  return (
    <SettingsPage currentHref={agenceRoutes.compte} subtitle={SUBTITLE}>
      {query.isError || query.data !== undefined ? (
        <Alert tone="danger" title="Votre fiche n’a pas pu être chargée">
          <Button
            variant="secondary"
            size="sm"
            onClick={() => {
              void query.refetch();
            }}
          >
            Réessayer
          </Button>
        </Alert>
      ) : (
        <div role="status" aria-label="Chargement de votre profil" className="flex flex-col gap-3">
          <Skeleton shape="block" className="h-32" />
          <Skeleton shape="block" className="h-48" />
        </div>
      )}
    </SettingsPage>
  );
}
