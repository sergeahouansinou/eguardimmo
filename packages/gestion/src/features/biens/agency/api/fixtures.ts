const uuid = (suffix: string): string => `0198b0b0-0000-7000-8000-${suffix.padStart(12, '0')}`;

export const IDS = {
  org: uuid('1'),
  unitDebt: uuid('a1'),
  unitPaid: uuid('a2'),
  unitVacant: uuid('a3'),
  property: uuid('b1'),
  unitType: uuid('c1'),
  leaseDebt: uuid('d1'),
  leasePaid: uuid('d2'),
  tenantDebt: uuid('e1'),
  tenantPaid: uuid('e2'),
  mandant: uuid('f1'),
  mandate: uuid('f2'),
  cover: uuid('90'),
  photo2: uuid('91'),
};

const eur = (amount: number) => ({ amount, currency: 'EUR' });

const mandate = {
  id: IDS.mandate,
  reference: 'M-2025-0142',
  status: 'active',
  end_date: '2027-08-31',
  to_renew: false,
  mandant: { id: IDS.mandant, display_name: 'Marc Chevalier' },
  fee: { kind: 'percentage', basis_points: 700, flat_amount: null, base: 'rent_and_charges', tax_mode: 'incl_tax' },
};

const unit = (id: string, reference: string, extra: Record<string, unknown> = {}) => ({
  id,
  reference,
  property: { id: IDS.property, name: 'Résidence République' },
  address: { line1: '14 rue de la République', line2: null, postal_code: '69002', city: 'Lyon', country: 'FR' },
  unit_type: { id: IDS.unitType, key: 'apartment', label: 'Appartement', semantic_key: 'residential' },
  surface_hundredths: 3800,
  floor: 3,
  characteristics: { rooms: 2, has_elevator: true, building_floors: 5, heating_mode: 'individual', heating_energy: 'gas' },
  cover_photo_id: null,
  photo_count: 0,
  is_archived: false,
  ...extra,
});

export const debtRow = {
  unit: unit(IDS.unitDebt, 'Apt 14', { cover_photo_id: IDS.cover, photo_count: 6 }),
  occupancy: 'rented',
  state: 'debt',
  lease: { id: IDS.leaseDebt, reference: 'B-2024-019', letting: 'furnished', is_main_unit: true, start_date: '2024-09-01', end_date: null, departure_on: null },
  tenants: [{ id: IDS.tenantDebt, display_name: 'Nadia Benali' }],
  mandate,
  rent: { rent: eur(40000), charges: eur(5000), vat: eur(0), total: eur(45000), deposit: eur(40000) },
  debt: { amount: eur(45000), oldest_due_date: '2026-11-05', days_late: 12, installments: 1 },
};

export const paidRow = {
  unit: unit(IDS.unitPaid, 'Apt 12'),
  occupancy: 'rented',
  state: 'up_to_date',
  lease: { id: IDS.leasePaid, reference: 'B-2024-018', letting: 'unfurnished', is_main_unit: true, start_date: '2024-09-01', end_date: '2027-08-31', departure_on: null },
  tenants: [{ id: IDS.tenantPaid, display_name: 'Thomas Girard' }],
  mandate,
  rent: { rent: eur(64000), charges: eur(6000), vat: eur(0), total: eur(70000), deposit: eur(64000) },
  debt: null,
};

export const vacantRow = {
  unit: unit(IDS.unitVacant, 'Studio 2', {
    unit_type: { id: IDS.unitType, key: 'studio', label: 'Studio', semantic_key: 'residential' },
    surface_hundredths: null,
    floor: null,
    characteristics: {},
  }),
  occupancy: 'vacant',
  state: 'vacant',
  lease: null,
  tenants: [],
  mandate: null,
  rent: null,
  debt: null,
};

export function portfolioPage(rows: readonly unknown[] = [debtRow, paidRow], meta: Record<string, unknown> = {}) {
  return {
    data: rows,
    meta: { page: 1, per_page: 25, total: rows.length, last_page: 1, as_of: '2026-11-17', ...meta },
    counts: { all: 14, debt: 3, notice: 1, vacant: 0, mandate_renewal: 2 },
    kpis: {
      units: { total: 14, rented: 14, vacant: 0, under_mandate: 14, mandants: 6 },
      month: { month: '2026-11', currency: 'EUR', rent_called: eur(1320000), rent_collected: eur(1194000), collection_rate_basis_points: 9000 },
      debt: { amount: eur(126000), units: 3 },
    },
    facets: {
      cities: ['Lyon', 'Villeurbanne'],
      unit_types: [{ id: IDS.unitType, label: 'Appartement' }],
      properties: [{ id: IDS.property, label: 'Résidence République' }],
      mandants: [{ id: IDS.mandant, label: 'Marc Chevalier' }],
      tenants: [{ id: IDS.tenantPaid, label: 'Thomas Girard' }],
    },
  };
}

export function unitDetail(row: Record<string, unknown> = paidRow, extra: Record<string, unknown> = {}) {
  return {
    data: {
      ...row,
      month: { month: '2026-11', collected: eur(70000), last_payment_on: '2026-11-03' },
      deposit_held: eur(64000),
      counts: { payments: 26, documents: 6, interventions: 2 },
      ...extra,
    },
  };
}

export const photosList = {
  data: [
    { id: IDS.cover, caption: 'Séjour', is_cover: true, position: 1, content_type: 'image/jpeg', size_bytes: 245812 },
    { id: IDS.photo2, caption: 'Cuisine', is_cover: false, position: 2, content_type: 'image/png', size_bytes: 1048576 },
  ],
};
