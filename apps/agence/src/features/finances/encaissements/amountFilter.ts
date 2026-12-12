export const AMOUNT_BRACKETS = [
  { value: "tous", label: "Tous les montants", min: 0, max: Number.POSITIVE_INFINITY },
  { value: "moins_500", label: "Moins de 500 €", min: 0, max: 50_000 },
  { value: "500_1000", label: "500 à 1 000 €", min: 50_000, max: 100_000 },
  { value: "plus_1000", label: "1 000 € et plus", min: 100_000, max: Number.POSITIVE_INFINITY },
] as const;

export const AMOUNT_OPTIONS = AMOUNT_BRACKETS.map(({ value, label }) => ({ value, label }));

export function inAmountBracket(amountMinor: number, bracket: string): boolean {
  const found = AMOUNT_BRACKETS.find((candidate) => candidate.value === bracket);
  return found === undefined || (amountMinor >= found.min && amountMinor < found.max);
}
