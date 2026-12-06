import { describe, expect, it } from 'vitest';
import { CURRENCIES, currencyDigits, currencyOfCountry, isCurrency, minorDigitsOf } from './currencies';

const ISO_DIGITS = {
  EUR: 2,
  CAD: 2,
  XOF: 0,
  XAF: 0,
  DZD: 2,
  DJF: 0,
  CDF: 2,
  TND: 3,
  GNF: 0,
  KMF: 0,
  HTG: 2,
  MGA: 2,
  BIF: 0,
  RWF: 0,
  STN: 2,
  SCR: 2,
  CHF: 2,
  VUV: 0,
};

const OPEN_COUNTRIES = {
  BE: 'EUR',
  BF: 'XOF',
  BI: 'BIF',
  BJ: 'XOF',
  CA: 'CAD',
  CD: 'CDF',
  CF: 'XAF',
  CG: 'XAF',
  CH: 'CHF',
  CI: 'XOF',
  CM: 'XAF',
  DJ: 'DJF',
  DZ: 'DZD',
  FR: 'EUR',
  GA: 'XAF',
  GN: 'GNF',
  HT: 'HTG',
  KM: 'KMF',
  LU: 'EUR',
  MC: 'EUR',
  MG: 'MGA',
  ML: 'XOF',
  NE: 'XOF',
  RW: 'RWF',
  SC: 'SCR',
  SN: 'XOF',
  ST: 'STN',
  TD: 'XAF',
  TG: 'XOF',
  TN: 'TND',
  VU: 'VUV',
};

describe('devises', () => {
  it('donne les décimales ISO 4217 de chaque devise ouverte', () => {
    expect(Object.fromEntries(CURRENCIES.map((currency) => [currency, currencyDigits(currency)]))).toEqual(ISO_DIGITS);
  });

  it('couvre les 31 pays ouverts par l’API', () => {
    expect(Object.keys(OPEN_COUNTRIES)).toHaveLength(31);
    expect(Object.fromEntries(Object.keys(OPEN_COUNTRIES).map((country) => [country, currencyOfCountry(country)]))).toEqual(OPEN_COUNTRIES);
    expect(currencyOfCountry('US')).toBeUndefined();
  });

  it('impose la table même quand Intl annonce autre chose', () => {
    expect(minorDigitsOf('MGA')).toBe(2);
    expect(minorDigitsOf('TND')).toBe(3);
    expect(minorDigitsOf('XOF')).toBe(0);
  });

  it('laisse Intl décider hors de la table, sans accepter le code comme devise ouverte', () => {
    expect(isCurrency('USD')).toBe(false);
    expect(minorDigitsOf('USD')).toBe(2);
    expect(minorDigitsOf('JPY')).toBe(0);
  });
});
