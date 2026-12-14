'use client';

import { Alert, Button, Card, CardTitle, Icon, PageHeader, ProgressBar, Select, TextField, Textarea } from '@eguardimmo/ui';
import { Send } from 'lucide-react';
import { ErrorBlock, LoadingBlock, QueryState } from '../../../outils/kit';
import type { ScreenProps } from '../../../outils/kit';
import { PlanLimitAlert } from '../../../orgapi/PlanLimitAlert';
import { LevelBadge } from '../LevelBadge';
import { RoleChoices } from '../RoleChoices';
import { groupRights } from '../roleGroups';
import { fullName, planLabel, seatsUsed } from '../rules';
import { INVITABLE_ROLES, ROLE_LABELS } from '../schemas';
import type { InvitableRole, TeamData } from '../schemas';
import { useRoles, useTeam } from '../source';
import { REQUIRED_TOTAL, filledRequired, requiredFieldsMessage, useInviteDraft } from '../useInviteDraft';

const ROLE_ORDER: readonly InvitableRole[] = ['gestionnaire', 'comptable', 'administrateur'];

const SECTIONS = [
  { id: 'ei-m', label: 'Collaborateur' },
  { id: 'ei-r', label: 'Rôle *' },
  { id: 'ei-b', label: 'Mandants confiés' },
  { id: 'ei-msg', label: 'Message' },
  { id: 'ei-d', label: 'Droits du rôle' },
] as const;

const RIGHT_ROWS: Readonly<Record<string, string>> = {
  mandants: 'Mandants et mandats',
  biens: 'Biens, locataires, baux',
  encaissements: 'Encaissements et impayés',
  reversements: 'Reversements, honoraires',
};

function AgencyRoleRights({ role, Link }: { role: InvitableRole; Link: ScreenProps['Link'] }) {
  const query = useRoles();
  if (query.isError) return <ErrorBlock title="Les droits des rôles n'ont pas pu être chargés" onRetry={query.refetch} />;
  if (query.data === undefined) return <LoadingBlock label="Chargement des droits du rôle" />;
  const groups = groupRights(query.data.domains).flatMap((group) => {
    const label = RIGHT_ROWS[group.id];
    return label === undefined ? [] : [{ key: group.id, label, ...group.levels[role] }];
  });
  const team = query.data.domains.find((domain) => domain.key === 'team');
  const rows = team ? [...groups, { key: 'team', label: 'Équipe et réglages', level: team.levels[role], partial: false }] : groups;
  return (
    <Card role="region" aria-labelledby="ei-d" className="px-4 py-3">
      <CardTitle as="h2" id="ei-d">
        Droits du rôle
      </CardTitle>
      <p className="text-caption text-fg-subtle">{ROLE_LABELS[role]}</p>
      <ul>
        {rows.map((row) => (
          <li key={row.key} className="flex min-h-9 items-center justify-between gap-2 border-t border-line py-1 text-body text-fg first:border-t-0">
            <span className="min-w-0 [overflow-wrap:anywhere]">{row.label}</span>
            <span className="flex shrink-0 flex-col items-end">
              <LevelBadge level={row.level} />
              {row.partial ? <span className="text-caption text-fg-subtle">selon le droit</span> : null}
            </span>
          </li>
        ))}
      </ul>
      <Link href="/equipe/roles" className="inline-flex min-h-6 items-center self-start text-caption font-medium text-action-on-subtle underline">
        Voir tous les droits
      </Link>
    </Card>
  );
}

function InviteForm({ Link, navigate, team }: ScreenProps & { team: TeamData }) {
  const { draft, set, errors, failure, planError, submit, pending } = useInviteDraft(navigate);
  const full = team.seatLimit !== null && seatsUsed(team.members) >= team.seatLimit;
  const filled = filledRequired(draft);
  const colleagues = team.members.filter((member) => member.status === 'actif' && INVITABLE_ROLES.some((role) => role === member.role));

  return (
    <>
      {full ? (
        <Alert tone="warning" title="Aucune place disponible">
          {planLabel(team.planName)} : toutes les places sont utilisées. Annulez une invitation en attente ou{' '}
          <Link href="/compte/abonnement" className="font-medium underline">
            changez de formule
          </Link>
          .
        </Alert>
      ) : null}
      <PlanLimitAlert error={planError} Link={Link} />
      {failure ? <Alert tone="danger" title="L'invitation n'a pas pu être envoyée">{failure}</Alert> : null}
      <div className="grid grid-cols-1 items-start gap-4 lg:grid-cols-[minmax(0,1fr)_300px] xl:grid-cols-[200px_minmax(0,1fr)_300px]">
        <div className="hidden flex-col gap-4 xl:flex">
          <nav aria-label="Aller à" className="flex flex-col gap-1">
            <span className="text-caption font-semibold text-fg-subtle">Aller à</span>
            {SECTIONS.map((section) => (
              <a key={section.id} href={`#${section.id}`} className="inline-flex min-h-7 items-center text-body text-fg-muted hover:text-fg">
                {section.label}
              </a>
            ))}
          </nav>
          {colleagues.length > 0 ? (
            <div className="flex flex-col gap-1">
              <span className="text-caption font-semibold text-fg-subtle">Remplir plus vite</span>
              <Select
                label="Copier les droits d’un collaborateur"
                placeholder="Choisir"
                options={colleagues.map((member) => ({ value: member.id, label: `${fullName(member)} (${ROLE_LABELS[member.role]})` }))}
                value=""
                onValueChange={(id) => {
                  const source = colleagues.find((member) => member.id === id);
                  const role = INVITABLE_ROLES.find((candidate) => candidate === source?.role);
                  if (role) set({ role });
                }}
              />
            </div>
          ) : null}
        </div>
        <div className="flex min-w-0 flex-col gap-3">
          <Card role="region" aria-labelledby="ei-m" className="px-4 py-3">
            <CardTitle as="h2" id="ei-m">
              Collaborateur
            </CardTitle>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <TextField label="Prénom *" placeholder="Ex. : Fatou" autoComplete="off" value={draft.firstName} error={errors.firstName} onChange={(event) => { set({ firstName: event.target.value }); }} />
              <TextField label="Nom *" placeholder="Ex. : Ndiaye" autoComplete="off" value={draft.lastName} error={errors.lastName} onChange={(event) => { set({ lastName: event.target.value }); }} />
            </div>
            <TextField
              label="E-mail *"
              type="email"
              placeholder="Ex. : fatou.ndiaye@example.com"
              hint="L'invitation est envoyée à cette adresse."
              autoComplete="off"
              value={draft.email}
              error={errors.email}
              onChange={(event) => { set({ email: event.target.value }); }}
            />
          </Card>
          <RoleChoices value={draft.role} roles={ROLE_ORDER} onChange={(role) => { set({ role }); }} />
          <Card role="region" aria-labelledby="ei-b" className="px-4 py-3">
            <CardTitle as="h2" id="ei-b">
              Mandants confiés
            </CardTitle>
            <p className="text-body font-medium text-fg">Tous les mandants</p>
            <span className="text-caption text-fg-subtle">
              Le périmètre limité à certains mandants n'est pas appliqué par le serveur : le collaborateur les voit tous, y compris ceux ajoutés plus tard, dans la limite des droits de son rôle.
            </span>
          </Card>
          <Card role="region" aria-labelledby="ei-msg" className="px-4 py-3">
            <CardTitle as="h2" id="ei-msg">
              Message
            </CardTitle>
            <Textarea
              label="Message personnel"
              placeholder="Ex. : Bonjour Fatou, voici ton accès pour suivre les loyers."
              value={draft.message}
              error={errors.message}
              onChange={(event) => { set({ message: event.target.value }); }}
            />
          </Card>
        </div>
        <aside className="flex min-w-0 flex-col gap-3">
          <AgencyRoleRights role={draft.role} Link={Link} />
          {team.twoFactorRequired ? <Alert tone="warning">Double authentification exigée dès la première connexion.</Alert> : null}
        </aside>
      </div>
      <div className="sticky bottom-0 z-10 flex flex-wrap items-center justify-end gap-3 rounded-lg border border-line bg-surface px-4 py-3">
        <div className="mr-auto flex min-w-0 flex-col gap-1">
          <ProgressBar value={Math.round((filled * 100) / REQUIRED_TOTAL)} label="Avancement des champs obligatoires" className="w-40" />
          <span className="text-caption text-fg-subtle" aria-live="polite">
            {requiredFieldsMessage(draft)}
          </span>
        </div>
        <Button variant="ghost" asChild>
          <Link href="/equipe">Annuler</Link>
        </Button>
        <Button onClick={submit} loading={pending} disabled={full}>
          <Icon icon={Send} />
          Envoyer l'invitation
        </Button>
      </div>
    </>
  );
}

export function AgencyInvitePage(props: ScreenProps) {
  const query = useTeam();
  return (
    <>
      <PageHeader
        Link={props.Link}
        breadcrumb={[{ label: 'Équipe', href: '/equipe' }, { label: 'Inviter un collaborateur' }]}
        title="Inviter un collaborateur"
        subtitle="Le collaborateur reçoit un lien valable 7 jours pour créer son accès."
      />
      <QueryState query={query} errorTitle="L'équipe n'a pas pu être chargée" loadingLabel="Chargement de l'équipe">
        {(team) => <InviteForm {...props} team={team} />}
      </QueryState>
    </>
  );
}
