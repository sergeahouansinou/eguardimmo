'use client';

import { ScrollText, UserPlus } from 'lucide-react';
import { useState } from 'react';
import { Alert, Button, Card, Icon, Select, Tab, TabList, TabPanel, Tabs, TextField } from '@eguardimmo/ui';
import { EmptyBlock, PageHeader, QueryState } from '../../outils/kit';
import type { ScreenProps } from '../../outils/kit';
import { MemberTable } from './MemberTable';
import { RolesCard, SecurityCard } from './RoleCards';
import { fullName, planLabel, seatsUsed } from './rules';
import { JournalFooter } from '../journal/JournalFooter';
import { ROLES, ROLE_LABELS } from './schemas';
import type { Member, TeamData } from './schemas';
import { useTeam } from './source';
import { useMemberDialogs } from './useMemberDialogs';

type TabId = 'tous' | 'actifs' | 'invitations' | 'desactives';

const TAB_STATUS: Record<Exclude<TabId, 'tous'>, Member['status']> = { actifs: 'actif', invitations: 'invite', desactives: 'desactive' };
const TAB_LABELS: Record<TabId, string> = { tous: 'Tous', actifs: 'Actifs', invitations: 'Invitations', desactives: 'Désactivés' };
const TAB_IDS = ['tous', 'actifs', 'invitations', 'desactives'] as const;

const fold = (text: string) => text.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();

export function seatsMessage(team: TeamData, noun = 'membre'): string {
  const active = team.members.filter((member) => member.status === 'actif').length;
  const invited = team.members.filter((member) => member.status === 'invite').length;
  if (team.seatLimit === null) return `${planLabel(team.planName)} : plusieurs ${noun}s inclus.`;
  const base = `${planLabel(team.planName)} : ${String(active)} ${active > 1 ? `${noun}s actifs` : `${noun} actif`} sur ${String(team.seatLimit)}.`;
  if (invited > 0 && seatsUsed(team.members) >= team.seatLimit) {
    return `${base} ${invited > 1 ? 'Les invitations en attente occuperont' : "L'invitation en attente occupera"} la dernière place.`;
  }
  const free = team.seatLimit - seatsUsed(team.members);
  const tail = free <= 0 ? 'Aucune place disponible.' : free === 1 ? '1 place disponible.' : `${String(free)} places disponibles.`;
  return `${base} ${tail}`;
}

function TeamContent({ Link, team }: { Link: ScreenProps['Link']; team: TeamData }) {
  const { actions, run, onAction, error, dialogs } = useMemberDialogs();
  const [tab, setTab] = useState<TabId>('tous');
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(25);

  const countFor = (id: TabId) => (id === 'tous' ? team.members.length : team.members.filter((member) => member.status === TAB_STATUS[id]).length);
  const needle = fold(search.trim());
  const rows = team.members.filter((member) => {
    if (tab !== 'tous' && member.status !== TAB_STATUS[tab]) return false;
    if (roleFilter !== 'all' && member.role !== roleFilter) return false;
    return needle === '' || fold(`${fullName(member)} ${member.email}`).includes(needle);
  });

  const pageCount = Math.max(1, Math.ceil(rows.length / pageSize));
  const currentPage = Math.min(page, pageCount);
  const pageRows = rows.slice((currentPage - 1) * pageSize, currentPage * pageSize);

  const roleOptions = [{ value: 'all', label: 'Rôle : Tous' }, ...ROLES.map((role) => ({ value: role, label: `Rôle : ${ROLE_LABELS[role]}` }))];

  return (
    <>
      <Alert tone="info">{seatsMessage(team)}</Alert>
      {error ? <Alert tone="danger" title="Opération impossible">{error}</Alert> : null}
      <Card role="region" aria-label="Liste des membres" className="px-4 py-3">
        <Tabs value={tab} defaultValue="tous" onValueChange={(value) => { setTab(TAB_IDS.find((id) => id === value) ?? 'tous'); setPage(1); }}>
          <TabList aria-label="Filtrer les membres par état">
            {TAB_IDS.map((id) => (
              <Tab key={id} value={id} count={countFor(id)}>
                {TAB_LABELS[id]}
              </Tab>
            ))}
          </TabList>
          <div className="flex flex-wrap items-end gap-2">
            <TextField
              label="Rechercher un membre"
              hideLabel
              type="search"
              placeholder="Nom, e-mail"
              className="sm:w-60"
              value={search}
              onChange={(event) => { setSearch(event.target.value); setPage(1); }}
            />
            <Select label="Filtrer par rôle" hideLabel placeholder="Rôle : Tous" className="w-full sm:w-[180px]" options={roleOptions} value={roleFilter} onValueChange={(value) => { setRoleFilter(value); setPage(1); }} />
          </div>
          <TabPanel value={tab}>
            {rows.length === 0 ? (
              <EmptyBlock title="Aucun membre ne correspond">Modifiez la recherche ou le filtre de rôle.</EmptyBlock>
            ) : (
              <MemberTable Link={Link} rows={pageRows} members={team.members} onAction={onAction} />
            )}
          </TabPanel>
          <JournalFooter
            page={currentPage}
            pageSize={pageSize}
            total={rows.length}
            navLabel="Pagination des membres"
            onPageChange={setPage}
            onPageSizeChange={(size) => { setPageSize(size); setPage(1); }}
          />
        </Tabs>
      </Card>
      <div className="grid grid-cols-1 items-start gap-3 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <RolesCard Link={Link} />
        <SecurityCard
          required={team.twoFactorRequired}
          pending={actions.setTwoFactorRequired.isPending}
          onChange={(required) => {
            void run(() => actions.setTwoFactorRequired.mutateAsync(required), required ? 'Double authentification exigée pour tous les membres.' : "Double authentification facultative pour les membres.");
          }}
        />
      </div>
      {dialogs}
    </>
  );
}

export function EquipePage({ Link, journal = true }: ScreenProps & { journal?: boolean }) {
  const query = useTeam();
  return (
    <>
      <PageHeader
        Link={Link}
        crumbs={[{ label: 'Compte', href: '/compte' }, { label: 'Équipe' }]}
        title="Équipe"
        description="Personnes qui gèrent le compte avec vous. Le rôle limite ce que chacune voit et modifie."
        actions={
          <>
            {journal ? (
              <Button variant="ghost" asChild>
                <Link href="/journal">
                  <Icon icon={ScrollText} />
                  Journal d'activité
                </Link>
              </Button>
            ) : null}
            <Button asChild>
              <Link href="/equipe/inviter">
                <Icon icon={UserPlus} />
                Inviter un collaborateur
              </Link>
            </Button>
          </>
        }
      />
      <QueryState query={query} errorTitle="L'équipe n'a pas pu être chargée" loadingLabel="Chargement de l'équipe">
        {(team) => <TeamContent Link={Link} team={team} />}
      </QueryState>
    </>
  );
}
