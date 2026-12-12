import { describe, expect, it } from 'vitest';
import type { LotRow } from '../schemas/lots';
import { lotsKpis } from './lotsKpis';

const lot = (overrides: Partial<LotRow>): LotRow => ({
  id: 'lot',
  name: 'Lot',
  immeubleId: 'imm',
  immeubleName: 'Immeuble',
  type: 'appartement',
  surface: 40,
  rooms: 2,
  floor: null,
  tenant: null,
  rent: null,
  listing: null,
  status: null,
  tantiemes: null,
  elevatorShares: null,
  leaseEnd: null,
  leaseNote: null,
  archived: false,
  ...overrides,
});

describe('lotsKpis', () => {
  it('compte les lots loués et vacants et additionne les loyers des seuls lots loués', () => {
    const kpis = lotsKpis([
      lot({ id: 'a', tenant: { id: 't1', name: 'Awa' }, rent: 70000 }),
      lot({ id: 'b', tenant: { id: 't2', name: 'Koffi' }, rent: 45000 }),
      lot({ id: 'c', rent: 99000 }),
    ]);
    expect(kpis).toEqual({ total: 3, rented: 2, vacant: 1, rentCalled: 115000 });
  });

  it('ne fabrique pas de total quand aucun loyer n’est connu', () => {
    expect(lotsKpis([lot({ tenant: { id: 't1', name: 'Awa' } })]).rentCalled).toBeNull();
    expect(lotsKpis([]).rentCalled).toBeNull();
  });
});
