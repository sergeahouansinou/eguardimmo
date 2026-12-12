'use client';

import { Alert, Badge, Button } from '@eguardimmo/ui';
import { QueryState } from '../../outils/kit';
import { fullName } from '../equipe/rules';
import type { Member, TeamData } from '../equipe/schemas';
import { useTeam } from '../equipe/source';
import { SettingRow, SettingsCard } from '../shared/SettingRow';

export function twoFactorCoverage(members: readonly Member[]): { active: number; enabled: number; missing: Member[] } {
  const active = members.filter((member) => member.status === 'actif');
  return {
    active: active.length,
    enabled: active.filter((member) => member.twoFactor === 'activee').length,
    missing: active.filter((member) => member.twoFactor === 'non-activee'),
  };
}

function coverageHint({ active, enabled }: { active: number; enabled: number }): string {
  if (active === 0) return 'Aucun membre actif.';
  return active > 1
    ? `${String(enabled)} sur ${String(active)} membres actifs ${enabled > 1 ? "l'ont" : "l'a"} activée`
    : `${String(enabled)} sur 1 membre actif ${enabled === 1 ? "l'a" : "ne l'a pas"} activée`;
}

function Rules({ team }: { team: TeamData }) {
  const coverage = twoFactorCoverage(team.members);
  const count = coverage.missing.length;
  return (
    <>
      <SettingRow title="Double authentification obligatoire" hint={coverageHint(coverage)}>
        <Badge tone={team.twoFactorRequired ? 'success' : 'neutral'}>{team.twoFactorRequired ? 'Exigée' : 'Facultative'}</Badge>
      </SettingRow>
      {count > 0 ? (
        <Alert tone="warning" title={`${String(count)} ${count > 1 ? 'membres sans' : 'membre sans'} double authentification`}>
          <span className="flex flex-wrap items-center gap-x-3 gap-y-1">
            {coverage.missing.map(fullName).join(', ')}
            <Button variant="link" size="sm" asChild>
              <a href="/equipe">Voir l'équipe</a>
            </Button>
          </span>
        </Alert>
      ) : null}
    </>
  );
}

export function AgencyRulesCard() {
  const query = useTeam();
  return (
    <SettingsCard
      id="regles-agence"
      title="Règles de l'agence"
      aside={
        <Button variant="link" size="sm" asChild>
          <a href="/equipe">Gérer dans Équipe</a>
        </Button>
      }
    >
      <QueryState query={query} errorTitle="Les règles de l'agence n'ont pas pu être chargées" loadingLabel="Chargement des règles de l'agence">
        {(team) => <Rules team={team} />}
      </QueryState>
    </SettingsCard>
  );
}
