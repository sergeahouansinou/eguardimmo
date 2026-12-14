'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Alert, Button, ColumnsMenu, EmptyState, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, ListCard, ListFooter, ListSearch, ListTabs, PageHeader } from '@eguardimmo/ui';
import type { FilterToken } from '@eguardimmo/ui';
import { Activity, KeyRound, SearchX, ShieldCheck, UserPlus, UserRound } from 'lucide-react';
import { useState } from 'react';
import { QueryState } from '../../../outils/kit';
import type { ScreenProps } from '../../../outils/kit';
import { seatsMessage } from '../EquipePage';
import { ROLES, ROLE_LABELS, STATUSES } from '../schemas';
import type { TeamData } from '../schemas';
import { useTeam } from '../source';
import { useMemberDialogs } from '../useMemberDialogs';
import { AgencyTeamTable, TEAM_COLUMNS } from './AgencyTeamTable';
import {
  DEFAULT_CRITERIA,
  SEARCH_IN,
  SEARCH_LABELS,
  STATUS_LABELS,
  TAB_LABELS,
  TAB_STATUS,
  TEAM_TABS,
  TWO_FACTOR,
  TWO_FACTOR_LABELS,
  criteriaFromSaved,
  pick,
  selectMembers,
} from './criteria';
import type { TeamCriteria, TeamTab } from './criteria';

const PAGE_SIZES = [25, 50, 100] as const;

function TeamList({ navigate, team }: { navigate: ScreenProps['navigate']; team: TeamData }) {
  const { onAction, error, dialogs } = useMemberDialogs();
  const [criteria, setCriteria] = useState<TeamCriteria>(DEFAULT_CRITERIA);
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState<number>(PAGE_SIZES[0]);
  const [columns, setColumns] = useState(() => TEAM_COLUMNS.map((column) => column.value));

  const change = (patch: Partial<TeamCriteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
  };
  const count = (tab: TeamTab) => (tab === 'all' ? team.members.length : team.members.filter((member) => member.status === TAB_STATUS[tab]).length);
  const rows = selectMembers(team.members, criteria);
  const pageCount = Math.max(1, Math.ceil(rows.length / pageSize));
  const currentPage = Math.min(page, pageCount);
  const shown = rows.slice((currentPage - 1) * pageSize, currentPage * pageSize);
  const first = rows.length === 0 ? 0 : (currentPage - 1) * pageSize + 1;

  const tokens: FilterToken[] = [
    ...criteria.roles.map((role) => ({ id: `role-${role}`, label: 'Rôle', value: ROLE_LABELS[role], onRemove: () => { change({ roles: criteria.roles.filter((value) => value !== role) }); } })),
    ...criteria.twoFactor.map((state) => ({ id: `2fa-${state}`, label: 'Double authentification', value: TWO_FACTOR_LABELS[state], onRemove: () => { change({ twoFactor: criteria.twoFactor.filter((value) => value !== state) }); } })),
    ...criteria.statuses.map((status) => ({ id: `etat-${status}`, label: 'État', value: STATUS_LABELS[status], onRemove: () => { change({ statuses: criteria.statuses.filter((value) => value !== status) }); } })),
  ];
  const reset = () => { change({ ...DEFAULT_CRITERIA, tab: criteria.tab, sort: criteria.sort }); };

  return (
    <>
      <Alert tone="info">{seatsMessage(team, 'collaborateur')}</Alert>
      {error ? <Alert tone="danger" title="Opération impossible">{error}</Alert> : null}
      <ListCard aria-label="Liste des membres">
        <ListTabs
          label="Filtrer les membres par état"
          value={criteria.tab}
          onValueChange={(next) => { change({ tab: TEAM_TABS.find((tab) => tab === next) ?? 'all' }); }}
          tabs={TEAM_TABS.filter((tab) => tab !== 'disabled' || count(tab) > 0 || criteria.tab === tab).map((tab) => ({ value: tab, label: TAB_LABELS[tab], count: count(tab) }))}
          end={<SavedViews screen="equipe" filters={{ ...criteria }} onApply={(saved) => { change(criteriaFromSaved(saved)); }} />}
        >
          <FilterBar end={<ColumnsMenu columns={TEAM_COLUMNS.map((column) => ({ value: column.value, label: column.label, locked: column.locked ?? false }))} visible={columns} onChange={setColumns} />}>
            <ListSearch
              label="Rechercher un membre"
              placeholder="Nom, e-mail, rôle…"
              value={criteria.search}
              onChange={(search) => { change({ search }); }}
              fields={SEARCH_IN.map((value) => ({ value, label: SEARCH_LABELS[value] }))}
              field={criteria.searchIn}
              onFieldChange={(field) => { change({ searchIn: SEARCH_IN.find((value) => value === field) ?? 'all' }); }}
            />
            <FilterButton label="Rôle" icon={UserRound} count={criteria.roles.length} onClear={() => { change({ roles: [] }); }}>
              <FilterOptions label="Rôle" options={ROLES.map((value) => ({ value, label: ROLE_LABELS[value] }))} selected={criteria.roles} onChange={(selected) => { change({ roles: pick(ROLES, selected) }); }} />
            </FilterButton>
            <FilterButton label="Double authentification" icon={ShieldCheck} count={criteria.twoFactor.length} onClear={() => { change({ twoFactor: [] }); }}>
              <FilterOptions label="Double authentification" options={TWO_FACTOR.map((value) => ({ value, label: TWO_FACTOR_LABELS[value] }))} selected={criteria.twoFactor} onChange={(selected) => { change({ twoFactor: pick(TWO_FACTOR, selected) }); }} />
            </FilterButton>
            <FilterButton label="État" icon={Activity} count={criteria.statuses.length} onClear={() => { change({ statuses: [] }); }}>
              <FilterOptions label="État" options={STATUSES.map((value) => ({ value, label: STATUS_LABELS[value] }))} selected={criteria.statuses} onChange={(selected) => { change({ statuses: pick(STATUSES, selected) }); }} />
            </FilterButton>
          </FilterBar>
          <FilterTokens tokens={tokens} onClearAll={reset} />
          {rows.length === 0 ? (
            <EmptyState icon={SearchX} title="Aucun membre ne correspond" description="Modifiez la recherche ou retirez des filtres.">
              <Button variant="secondary" onClick={reset}>
                Réinitialiser les filtres
              </Button>
            </EmptyState>
          ) : (
            <AgencyTeamTable
              navigate={navigate}
              rows={shown}
              members={team.members}
              visible={columns}
              sort={criteria.sort}
              onSort={() => { change({ sort: criteria.sort === 'asc' ? 'desc' : 'asc' }); }}
              onAction={onAction}
            />
          )}
          <ListFooter
            summary={`Affichage de ${String(first)} à ${String(first + shown.length - (shown.length === 0 ? 0 : 1))} sur ${String(rows.length)}`}
            pageSize={pageSize}
            pageSizes={PAGE_SIZES}
            onPageSizeChange={(size) => { setPageSize(size); setPage(1); }}
            page={currentPage}
            hasPrevious={currentPage > 1}
            hasNext={currentPage < pageCount}
            onPrevious={() => { setPage(currentPage - 1); }}
            onNext={() => { setPage(currentPage + 1); }}
          />
        </ListTabs>
      </ListCard>
      {dialogs}
    </>
  );
}

export function AgencyTeamPage({ Link, navigate }: ScreenProps) {
  const query = useTeam();
  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Compte', href: '/compte' }, { label: 'Équipe' }]}
        title="Équipe"
        subtitle="Collaborateurs du cabinet. Le rôle limite ce que chacun voit et modifie."
        actions={
          <>
            <Button variant="secondary" asChild>
              <Link href="/equipe/roles">
                <Icon icon={KeyRound} />
                Rôles et droits
              </Link>
            </Button>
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
        {(team) => <TeamList navigate={navigate} team={team} />}
      </QueryState>
    </>
  );
}
