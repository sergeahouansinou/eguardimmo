import { describe, expect, it } from 'vitest';
import { sumMoney } from './totals';

describe('sumMoney', () => {
  it('additionne des montants de même devise en unités mineures', () => {
    expect(sumMoney([{ amount: 10, currency: 'EUR' }, { amount: 5, currency: 'EUR' }])).toEqual({ amount: 15, currency: 'EUR' });
  });

  it('refuse une liste vide ou mêlant les devises', () => {
    expect(sumMoney([])).toBeNull();
    expect(sumMoney([{ amount: 10, currency: 'EUR' }, { amount: 5, currency: 'XOF' }])).toBeNull();
  });
});
