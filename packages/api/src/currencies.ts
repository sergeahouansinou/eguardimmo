export const CURRENCIES = ['EUR', 'XOF', 'CAD', 'XAF', 'DZD', 'DJF', 'CDF', 'TND', 'GNF', 'KMF', 'HTG', 'MGA', 'BIF', 'RWF', 'STN', 'SCR', 'CHF', 'VUV'] as const;
export type Currency = (typeof CURRENCIES)[number];

interface CurrencyInfo {
  digits: number;
  label: string;
  symbol: string;
}

const CURRENCY_INFO: Readonly<Record<Currency, CurrencyInfo>> = {
  EUR: { digits: 2, label: 'Euro', symbol: '€' },
  XOF: { digits: 0, label: 'Franc CFA', symbol: 'FCFA' },
  CAD: { digits: 2, label: 'Dollar canadien', symbol: '$CA' },
  XAF: { digits: 0, label: 'Franc CFA BEAC', symbol: 'FCFA' },
  DZD: { digits: 2, label: 'Dinar algérien', symbol: 'DZD' },
  DJF: { digits: 0, label: 'Franc djiboutien', symbol: 'DJF' },
  CDF: { digits: 2, label: 'Franc congolais', symbol: 'CDF' },
  TND: { digits: 3, label: 'Dinar tunisien', symbol: 'TND' },
  GNF: { digits: 0, label: 'Franc guinéen', symbol: 'GNF' },
  KMF: { digits: 0, label: 'Franc comorien', symbol: 'KMF' },
  HTG: { digits: 2, label: 'Gourde haïtienne', symbol: 'HTG' },
  MGA: { digits: 2, label: 'Ariary malgache', symbol: 'MGA' },
  BIF: { digits: 0, label: 'Franc burundais', symbol: 'BIF' },
  RWF: { digits: 0, label: 'Franc rwandais', symbol: 'RWF' },
  STN: { digits: 2, label: 'Dobra de Sao Tomé', symbol: 'STN' },
  SCR: { digits: 2, label: 'Roupie des Seychelles', symbol: 'SCR' },
  CHF: { digits: 2, label: 'Franc suisse', symbol: 'CHF' },
  VUV: { digits: 0, label: 'Vatu', symbol: 'VUV' },
};

const COUNTRY_CURRENCIES: Readonly<Partial<Record<string, Currency>>> = {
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
  GW: 'XOF',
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

export const isCurrency = (code: string): code is Currency => CURRENCIES.some((currency) => currency === code);

export const currencyDigits = (currency: Currency): number => CURRENCY_INFO[currency].digits;

export const currencyLabel = (currency: Currency): string => CURRENCY_INFO[currency].label;

export const currencySymbol = (currency: Currency): string => CURRENCY_INFO[currency].symbol;

export const currencyOfCountry = (country: string): Currency | undefined => COUNTRY_CURRENCIES[country];

export function minorDigitsOf(code: string): number {
  if (isCurrency(code)) return currencyDigits(code);
  return new Intl.NumberFormat('fr-FR', { style: 'currency', currency: code }).resolvedOptions().maximumFractionDigits ?? 2;
}
