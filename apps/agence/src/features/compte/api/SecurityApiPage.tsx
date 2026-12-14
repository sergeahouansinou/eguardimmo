"use client";

import { DeletionCard, DevicesCard, HubLink, useAccountDevices, useAccountIdentity, useAccountSecurity } from "@eguardimmo/shell";
import { Alert, Badge, Card, CardTitle, Switch } from "@eguardimmo/ui";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import Link from "next/link";
import { useState } from "react";
import { SectionCard } from "@/components/ui/SectionCard";
import { agenceRoutes } from "@/espace/routes";
import { useNotify } from "@/features/kit/notify";
import { SettingsPage } from "@/features/kit/SettingsPage";
import { StaticRow } from "@/features/reglages/SettingRow";
import { fetchSignInActivity, saveTwoFactorRequirement } from "./profileApi";
import type { OrgMember } from "./profileApi";
import { formatDay, formatMoment, teamKey, useAccountSession, useOrgMembers } from "./session";

const SUBTITLE = "Règles de l’agence et résumé de votre propre connexion.";
const pending = (failed: boolean) => (failed ? "Non vérifiable pour le moment" : "Chargement…");

function coverage(members: readonly OrgMember[]): string {
  const active = members.filter((member) => member.status === "active");
  const enabled = active.filter((member) => member.two_factor === "enabled").length;
  return `${String(enabled)} ${active.length > 1 ? "collaborateurs" : "collaborateur"} sur ${String(active.length)} ${enabled > 1 ? "l’ont" : "l’a"} activée`;
}

function Missing({ members, required }: { members: readonly OrgMember[]; required: boolean }) {
  const missing = members.filter((member) => member.status === "active" && member.two_factor === "disabled");
  if (missing.length === 0) return null;
  const names = missing.map((member) => `${member.first_name} ${member.last_name}`).join(", ");
  return (
    <Alert tone="warning" title={`${names} ${missing.length > 1 ? "n’ont" : "n’a"} pas encore activé la double authentification`}>
      <span className="flex flex-wrap items-center gap-x-3 gap-y-1">
        {required ? "L’activation est exigée pour accéder à l’espace de l’agence." : null}
        <Link href="/equipe" className="font-medium underline">
          Voir l’équipe
        </Link>
      </span>
    </Alert>
  );
}

function MyConnection() {
  const { client } = useAccountSession();
  const security = useAccountSecurity(client);
  const devices = useAccountDevices(client);
  const activity = useQuery({ queryKey: ["agence", "compte", "connexions"], queryFn: () => fetchSignInActivity(client) });
  const passwordDetail = () => {
    if (security.data?.hasPassword === false) return "Aucun : vous vous connectez avec Google ou Apple";
    if (activity.data === undefined) return pending(activity.isError);
    return activity.data.password_changed_at === null ? "Aucune modification enregistrée" : `Modifié le ${formatDay(activity.data.password_changed_at)}`;
  };
  const twoFactor = security.data?.twoFactor;
  const linked = security.data?.linkedAccounts.filter((account) => account.linked).map((account) => (account.provider === "google" ? "Google" : "Apple"));
  return (
    <Card role="region" aria-labelledby="ma-connexion" className="gap-1 p-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <CardTitle as="h2" id="ma-connexion">
          Ma connexion
        </CardTitle>
        <HubLink path="/compte/securite" label="Gérer dans Mon compte" hint="votre connexion" />
      </div>
      <div className="flex flex-col">
        <StaticRow title="Adresse e-mail">
          {security.data === undefined ? (
            pending(security.isError)
          ) : (
            <>
              <span className="[overflow-wrap:anywhere]">{security.data.email}</span>
              <Badge tone={security.data.emailVerified ? "success" : "warning"}>{security.data.emailVerified ? "Vérifiée" : "Non vérifiée"}</Badge>
              <HubLink path="/compte/securite" label="Modifier" hint="l’adresse e-mail" />
            </>
          )}
        </StaticRow>
        <StaticRow title="Mot de passe">{passwordDetail()}</StaticRow>
        <StaticRow title="Double authentification">
          {twoFactor === undefined ? (
            pending(security.isError)
          ) : (
            <>
              {twoFactor.enabled ? <span>{`Application d’authentification · ${String(twoFactor.backupCodesRemaining)} codes de secours`}</span> : null}
              <Badge tone={twoFactor.enabled ? "success" : "warning"}>{twoFactor.enabled ? "Activée" : "Non activée"}</Badge>
              <HubLink path="/compte/securite/double-authentification" label="Gérer" hint="la double authentification" />
            </>
          )}
        </StaticRow>
        <StaticRow title="Comptes liés">
          {linked === undefined ? (
            pending(security.isError)
          ) : (
            <>
              <span>{linked.length === 0 ? "Aucun" : linked.join(" · ")}</span>
              <HubLink path="/compte/comptes-lies" label="Gérer" hint="les comptes liés" />
            </>
          )}
        </StaticRow>
        <StaticRow title="Appareils connectés" hint="Application mobile">
          {devices.data === undefined ? pending(devices.isError) : `${String(devices.data.length)} ${devices.data.length > 1 ? "appareils" : "appareil"}`}
        </StaticRow>
      </div>
    </Card>
  );
}

function SignInLog() {
  const { client } = useAccountSession();
  const identity = useAccountIdentity(client);
  const activity = useQuery({ queryKey: ["agence", "compte", "connexions"], queryFn: () => fetchSignInActivity(client) });
  const device = () => {
    if (activity.data === undefined) return pending(activity.isError);
    return activity.data.last_new_device_at === null ? "Aucun" : formatDay(activity.data.last_new_device_at);
  };
  return (
    <Card role="region" aria-labelledby="journal-connexion" className="gap-1 p-4">
      <CardTitle as="h2" id="journal-connexion">
        Journal de connexion
      </CardTitle>
      <div className="flex flex-col">
        <StaticRow title="Dernière connexion">
          {identity.data === undefined ? pending(identity.isError) : identity.data.lastLoginAt === null ? "—" : formatMoment(identity.data.lastLoginAt)}
        </StaticRow>
        <StaticRow title="Connexion précédente">
          {identity.data === undefined ? pending(identity.isError) : identity.data.previousLoginAt === null ? "—" : formatMoment(identity.data.previousLoginAt)}
        </StaticRow>
        <StaticRow title="Échecs en 30 jours">{activity.data === undefined ? pending(activity.isError) : String(activity.data.failed_attempts)}</StaticRow>
        <StaticRow title="Nouvel appareil">{device()}</StaticRow>
      </div>
    </Card>
  );
}

export function SecurityApiPage() {
  const { client, organizationId, role } = useAccountSession();
  const queryClient = useQueryClient();
  const notify = useNotify();
  const team = useOrgMembers();
  const [draft, setDraft] = useState<boolean | null>(null);
  const [saving, setSaving] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);
  const editable = role === "owner" || role === "admin";
  const required = team.data?.meta.two_factor_required;
  const checked = draft ?? required ?? false;

  const submit = async () => {
    setFormError(null);
    setSaving(true);
    try {
      await saveTwoFactorRequirement(client, organizationId, checked);
      await queryClient.invalidateQueries({ queryKey: teamKey(organizationId) });
      setDraft(null);
      notify.success("Règle de l’agence enregistrée");
    } catch {
      setFormError("L’enregistrement a échoué. Réessayez.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <SettingsPage
      currentHref={agenceRoutes.compteSecurite}
      subtitle={SUBTITLE}
      {...(editable && required !== undefined
        ? {
            dirty: checked !== required,
            saving,
            formError,
            onSubmit: (event) => {
              event.preventDefault();
              void submit();
            },
            onCancel: () => {
              setDraft(null);
              setFormError(null);
            },
          }
        : {})}
    >
      <div className="grid min-w-0 items-start gap-3 xl:grid-cols-[minmax(0,1fr)_300px]">
        <div className="flex min-w-0 flex-col gap-3">
          <SectionCard title="Règles de l’agence">
            {team.data === undefined ? (
              <p className="text-body text-fg-muted">{pending(team.isError)}</p>
            ) : (
              <>
                <StaticRow title="Double authentification obligatoire" hint={coverage(team.data.data)}>
                  {editable ? (
                    <Switch label="Double authentification obligatoire" hideLabel checked={checked} onCheckedChange={setDraft} />
                  ) : (
                    <Badge tone={checked ? "success" : "neutral"}>{checked ? "Exigée" : "Facultative"}</Badge>
                  )}
                </StaticRow>
                <Missing members={team.data.data} required={team.data.meta.two_factor_required} />
              </>
            )}
          </SectionCard>
          <MyConnection />
          <DevicesCard client={client} />
          <DeletionCard />
        </div>
        <aside className="flex min-w-0 flex-col gap-3">
          <SignInLog />
        </aside>
      </div>
    </SettingsPage>
  );
}
