import type { Money } from './model';

export function sumMoney(values: readonly Money[]): Money | null {
  const [first] = values;
  if (!first || values.some((value) => value.currency !== first.currency)) return null;
  return { amount: values.reduce((total, value) => total + value.amount, 0), currency: first.currency };
}
