import { parseMoneyInput } from '../money';
import type { Money } from './model';

export type Minimum = { kind: 'none' } | { kind: 'invalid' } | { kind: 'amount'; minor: number };

export function parseMinimum(text: string, currency: Money['currency']): Minimum {
  if (text.trim() === '') return { kind: 'none' };
  const minor = parseMoneyInput(text, currency);
  return minor === null ? { kind: 'invalid' } : { kind: 'amount', minor };
}

export const atLeast = (minimum: Minimum, amount: number): boolean => minimum.kind !== 'amount' || amount >= minimum.minor;
