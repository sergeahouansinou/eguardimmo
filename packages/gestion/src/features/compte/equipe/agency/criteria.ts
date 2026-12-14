import { lastLoginLabel, scopeLabel } from '../format';
import { fullName } from '../rules';
import { ROLES, ROLE_LABELS, STATUSES } from '../schemas';
import type { Member, MemberStatus, Role } from '../schemas';

export const TEAM_TABS = ['all', 'active', 'invited', 'disabled'] as const;
export type TeamTab = (typeof TEAM_TABS)[number];

export const TAB_STATUS: Record<Exclude<TeamTab, 'all'>, MemberStatus> = { active: 'actif', invited: 'invite', disabled: 'desactive' };
export const TAB_LABELS: Record<TeamTab, string> = { all: 'Tous', active: 'Actifs', invited: 'Invitations', disabled: 'Désactivés' };

export const SEARCH_IN = ['all', 'name', 'email', 'role'] as const;
export type SearchIn = (typeof SEARCH_IN)[number];
export const SEARCH_LABELS: Record<SearchIn, string> = { all: 'Tout', name: 'Nom', email: 'E-mail', role: 'Rôle' };

export const TWO_FACTOR = ['activee', 'non-activee', 'a-l-acceptation'] as const;
export const TWO_FACTOR_LABELS: Record<Member['twoFactor'], string> = { activee: 'Activée', 'non-activee': 'Non activée', 'a-l-acceptation': 'À l’acceptation' };
export const STATUS_LABELS: Record<MemberStatus, string> = { actif: 'Actif', invite: 'Invitation envoyée', desactive: 'Désactivé' };

export interface TeamCriteria {
  tab: TeamTab;
  search: string;
  searchIn: SearchIn;
  roles: Role[];
  twoFactor: Member['twoFactor'][];
  statuses: MemberStatus[];
  sort: 'asc' | 'desc' | null;
}

export const DEFAULT_CRITERIA: TeamCriteria = { tab: 'all', search: '', searchIn: 'all', roles: [], twoFactor: [], statuses: [], sort: null };

export function pick<T extends string>(allowed: readonly T[], selected: readonly string[]): T[] {
  return allowed.filter((value) => selected.includes(value));
}

export function criteriaFromSaved(saved: Readonly<Record<string, unknown>>): TeamCriteria {
  const list = (value: unknown): string[] => (Array.isArray(value) ? value.filter((entry) => typeof entry === 'string') : []);
  return {
    tab: TEAM_TABS.find((tab) => tab === saved.tab) ?? 'all',
    search: typeof saved.search === 'string' ? saved.search : '',
    searchIn: SEARCH_IN.find((field) => field === saved.searchIn) ?? 'all',
    roles: pick(ROLES, list(saved.roles)),
    twoFactor: pick(TWO_FACTOR, list(saved.twoFactor)),
    statuses: pick(STATUSES, list(saved.statuses)),
    sort: saved.sort === 'asc' || saved.sort === 'desc' ? saved.sort : null,
  };
}

export function portfolioLabel(member: Member): string {
  return member.scope.type === 'all' ? 'Tous les mandants' : scopeLabel(member);
}

export function connectionLabel(member: Member, today: string): string {
  return member.self ? 'En ligne' : lastLoginLabel(member, today);
}

const fold = (text: string) => text.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();

export function selectMembers(members: readonly Member[], criteria: TeamCriteria): Member[] {
  const needle = fold(criteria.search.trim());
  const texts: Record<Exclude<SearchIn, 'all'>, (member: Member) => string> = { name: fullName, email: (member) => member.email, role: (member) => ROLE_LABELS[member.role] };
  const fields = criteria.searchIn === 'all' ? [texts.name, texts.email, texts.role] : [texts[criteria.searchIn]];
  const rows = members.filter((member) => {
    if (criteria.tab !== 'all' && member.status !== TAB_STATUS[criteria.tab]) return false;
    if (criteria.roles.length > 0 && !criteria.roles.includes(member.role)) return false;
    if (criteria.twoFactor.length > 0 && !criteria.twoFactor.includes(member.twoFactor)) return false;
    if (criteria.statuses.length > 0 && !criteria.statuses.includes(member.status)) return false;
    return needle === '' || fields.some((text) => fold(text(member)).includes(needle));
  });
  if (criteria.sort === null) return rows;
  const direction = criteria.sort === 'asc' ? 1 : -1;
  return rows.toSorted((a, b) => direction * `${a.lastName} ${a.firstName}`.localeCompare(`${b.lastName} ${b.firstName}`, 'fr'));
}
