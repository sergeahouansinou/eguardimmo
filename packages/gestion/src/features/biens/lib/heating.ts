export const HEATING_MODES: Readonly<Record<string, string>> = { individual: 'Individuel', collective: 'Collectif' };

export const HEATING_ENERGIES: Readonly<Record<string, string>> = {
  gas: 'Gaz',
  electric: 'Électricité',
  fuel_oil: 'Fioul',
  wood: 'Bois',
  heat_pump: 'Pompe à chaleur',
  district: 'Réseau de chaleur',
};

export function heatingSummary(mode: unknown, energy: unknown): string | null {
  const read = (labels: Readonly<Record<string, string>>, value: unknown): string | null =>
    typeof value === 'string' && value !== '' ? (labels[value] ?? value) : null;
  const parts = [read(HEATING_MODES, mode), read(HEATING_ENERGIES, energy)].filter((part): part is string => part !== null);
  const [first, second] = parts;
  if (first === undefined) return null;
  return second === undefined ? first : `${first}, ${second.charAt(0).toLocaleLowerCase('fr-FR')}${second.slice(1)}`;
}
