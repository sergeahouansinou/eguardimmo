import { describe, expect, it } from 'vitest';
import { groupRights } from './roleGroups';
import { ROLE_MATRIX_ROWS } from './roles.fixtures';

const LEVELS = { r: 'read', p: 'prepare', w: 'write', '2': 'write_two_factor', '-': 'none' } as const;

function domain(key: string, levels: string) {
  const level = (index: number) => LEVELS[levels.charAt(index) as keyof typeof LEVELS];
  return { key, label: key, levels: { titulaire: level(0), administrateur: level(1), gestionnaire: level(2), comptable: level(3) }, twoFactor: false, highlighted: false };
}

describe('groupRights', () => {
  it('range chaque domaine réel du serveur dans une ligne, sans en perdre', () => {
    const domains = ROLE_MATRIX_ROWS.map(([key, levels]) => domain(key, levels));
    const rows = groupRights(domains);
    expect(rows.reduce((total, row) => total + row.domainCount, 0)).toBe(ROLE_MATRIX_ROWS.length);
    expect(rows.map((row) => row.label)).toContain('Autres droits');
  });

  it('prend le niveau le plus haut du groupe et signale quand il varie', () => {
    const [row] = groupRights([domain('mandates', 'wwwr'), domain('parties_sensitive', '222-')]);
    expect(row?.levels.titulaire).toEqual({ level: 'write_two_factor', partial: true });
    expect(row?.levels.comptable).toEqual({ level: 'read', partial: true });
    const [uniform] = groupRights([domain('documents', 'wwwr')]);
    expect(uniform?.levels.gestionnaire).toEqual({ level: 'write', partial: false });
  });

  it('range un domaine inconnu dans « Autres droits » et omet les groupes vides', () => {
    const rows = groupRights([domain('nouveau_domaine', 'wwww')]);
    expect(rows).toHaveLength(1);
    expect(rows[0]).toMatchObject({ id: 'autres', label: 'Autres droits', domainCount: 1 });
    expect(groupRights([])).toEqual([]);
  });
});
