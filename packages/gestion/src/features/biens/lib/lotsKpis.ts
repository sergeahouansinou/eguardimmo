import type { LotRow } from '../schemas/lots';

export interface LotsKpis {
  total: number;
  rented: number;
  vacant: number;
  rentCalled: number | null;
}

export function lotsKpis(lots: readonly LotRow[]): LotsKpis {
  const rented = lots.filter((lot) => lot.tenant !== null);
  const rents = rented.flatMap((lot) => (lot.rent === null ? [] : [lot.rent]));
  return {
    total: lots.length,
    rented: rented.length,
    vacant: lots.length - rented.length,
    rentCalled: rents.length === 0 ? null : rents.reduce((sum, rent) => sum + rent, 0),
  };
}
