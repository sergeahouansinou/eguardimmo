'use client';

import { Send } from 'lucide-react';
import { Alert, Button, Card, CardTitle, Icon, TextField, Textarea } from '@eguardimmo/ui';
import { PageHeader, QueryState } from '../../outils/kit';
import type { ScreenProps } from '../../outils/kit';
import { PlanLimitAlert } from '../../orgapi/PlanLimitAlert';
import { RoleChoices } from './RoleChoices';
import { RoleRights } from './RoleRights';
import { planLabel, seatsUsed } from './rules';
import type { TeamData } from './schemas';
import { useTeam } from './source';
import { requiredFieldsMessage, useInviteDraft } from './useInviteDraft';

export { requiredFieldsMessage };

function InviteForm({ Link, navigate, team }: ScreenProps & { team: TeamData }) {
  const { draft, set, errors, failure, planError, submit, pending } = useInviteDraft(navigate);
  const full = team.seatLimit !== null && seatsUsed(team.members) >= team.seatLimit;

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
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <div className="flex min-w-0 flex-col gap-3">
          <Card role="region" aria-labelledby="ei-m" className="px-4 py-3">
            <CardTitle as="h2" id="ei-m">
              Membre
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
          <RoleChoices value={draft.role} onChange={(role) => { set({ role }); }} />
          <Card role="region" aria-labelledby="ei-b" className="px-4 py-3">
            <CardTitle as="h2" id="ei-b">
              Biens accessibles
            </CardTitle>
            <p className="text-body font-medium text-fg">Tous les biens</p>
            <span className="text-caption text-fg-subtle">
              Le périmètre limité à certains biens n'est pas appliqué par le serveur : le membre voit tous les biens, y compris ceux ajoutés plus tard, dans la limite des droits de son rôle.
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
          <RoleRights role={draft.role} Link={Link} />
          {team.twoFactorRequired ? <Alert tone="warning">Double authentification exigée à la connexion.</Alert> : null}
        </aside>
      </div>
      <div className="flex flex-wrap items-center justify-end gap-2">
        <span className="mr-auto text-caption text-fg-subtle" aria-live="polite">
          {requiredFieldsMessage(draft)}
        </span>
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

export function EquipeInvitePage(props: ScreenProps) {
  const query = useTeam();
  return (
    <>
      <PageHeader
        Link={props.Link}
        crumbs={[{ label: 'Équipe', href: '/equipe' }, { label: 'Inviter un collaborateur' }]}
        title="Inviter un collaborateur"
        description="Le collaborateur reçoit un lien valable 7 jours pour créer son accès."
      />
      <QueryState query={query} errorTitle="L'équipe n'a pas pu être chargée" loadingLabel="Chargement de l'équipe">
        {(team) => <InviteForm {...props} team={team} />}
      </QueryState>
    </>
  );
}
