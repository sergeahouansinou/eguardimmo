import { describe, expect, it } from 'vitest';
import { debtLineOf, isAmountText, matchesAge, matchesAmount, matchesTenure, summarizeDebts } from './debtView';
import type { Tenant } from './schemas';

const TODAY = '2026-11-13';
const tenant = (patch: Partial<Tenant>): Tenant => ({
  id: 'koffi-adjovi', kind: 'particulier', civility: 'M.', firstName: 'Koffi', lastName: 'Adjovi', companyName: '', phone: '', email: '', address: '', profession: '',
  birthDate: null, idDocType: null, idExpiry: null, idFileName: null, ibanLast4: null, idLast4: null, since: '2023-04-01', unitId: null, status: 'actif', state: 'a_jour',
  balance: 0, portalActive: true, portalInvitedOn: null, lateSince: null, ...patch,
});

describe('debtLineOf', () => {
  it('lit le solde négatif et l’ancienneté depuis lateSince', () => {
    expect(debtLineOf(tenant({ balance: -85000, lateSince: '2026-11-01' }), { balanceOff: false, debt: null, daysOverdue: undefined }, TODAY)).toEqual({ amount: 85000, currency: 'EUR', days: 12 });
    expect(debtLineOf(tenant({ balance: 0 }), { balanceOff: false, debt: null, daysOverdue: undefined }, TODAY)).toBeNull();
  });

  it('lit la dette du recouvrement quand le solde du bail est indisponible', () => {
    expect(debtLineOf(tenant({}), { balanceOff: true, debt: { amount: 220000, currency: 'XOF' }, daysOverdue: 72 }, TODAY)).toEqual({ amount: 220000, currency: 'XOF', days: 72 });
    expect(debtLineOf(tenant({}), { balanceOff: true, debt: { amount: 0, currency: 'EUR' }, daysOverdue: 3 }, TODAY)).toBeNull();
    expect(debtLineOf(tenant({}), { balanceOff: true, debt: { amount: 500, currency: 'EUR' }, daysOverdue: undefined, fallbackSince: '2026-11-03' }, TODAY)?.days).toBe(10);
  });
});

describe('summarizeDebts', () => {
  it('cumule le montant et retient la dette la plus ancienne', () => {
    expect(summarizeDebts([{ amount: 100, currency: 'EUR', days: 5 }, { amount: 250, currency: 'EUR', days: 40 }, { amount: 10, currency: 'EUR', days: null }])).toEqual({ count: 3, total: { amount: 360, currency: 'EUR' }, oldestDays: 40 });
  });

  it('ne somme pas des devises différentes', () => {
    expect(summarizeDebts([{ amount: 100, currency: 'EUR', days: 5 }, { amount: 250, currency: 'XOF', days: 6 }]).total).toBeNull();
    expect(summarizeDebts([])).toEqual({ count: 0, total: null, oldestDays: null });
  });
});

describe('filtres', () => {
  it('classe l’ancienneté par tranche, bornes comprises', () => {
    const line = (days: number | null) => ({ amount: 1, currency: 'EUR' as const, days });
    expect(matchesAge(line(30), '0_30')).toBe(true);
    expect(matchesAge(line(31), '0_30')).toBe(false);
    expect(matchesAge(line(31), '31_60')).toBe(true);
    expect(matchesAge(line(91), 'over_90')).toBe(true);
    expect(matchesAge(line(null), '0_30')).toBe(false);
    expect(matchesAge(null, '0_30')).toBe(false);
  });

  it('classe l’entrée dans les lieux sur des intervalles semi-ouverts', () => {
    expect(matchesTenure('2025-11-14', TODAY, 'under_1y')).toBe(true);
    expect(matchesTenure('2025-11-13', TODAY, 'under_1y')).toBe(false);
    expect(matchesTenure('2025-11-13', TODAY, '1_3y')).toBe(true);
    expect(matchesTenure('2023-11-13', TODAY, '1_3y')).toBe(false);
    expect(matchesTenure('2023-11-13', TODAY, 'over_3y')).toBe(true);
    expect(matchesTenure('', TODAY, 'over_3y')).toBe(false);
  });

  it('borne le montant dû et ignore une saisie invalide', () => {
    const line = { amount: 85000, currency: 'EUR' as const, days: 1 };
    expect(matchesAmount(line, '850', '')).toBe(true);
    expect(matchesAmount(line, '850,01', '')).toBe(false);
    expect(matchesAmount(line, '', '850')).toBe(true);
    expect(matchesAmount(line, '', '849')).toBe(false);
    expect(matchesAmount(null, '1', '')).toBe(false);
    expect(matchesAmount(null, '', '')).toBe(true);
    expect(isAmountText('1 250')).toBe(true);
    expect(isAmountText('12x')).toBe(false);
  });
});
