import { moneyText } from '../labels';
import type { Money } from '../model';
import type { Mandant } from './schemas';

const TYPE_LABEL: Record<Mandant['type'], string> = {
  individual: 'Particulier',
  civil_company: 'Société civile',
  joint_ownership: 'Indivision',
  company: 'Société',
};

export const legalText = (mandant: Mandant): string => mandant.legal_form?.label ?? TYPE_LABEL[mandant.type];

export const dashMoney = (value: Money | null | undefined): string => (value ? moneyText(value) : '—');

export const basisText = (basisPoints: number): string => `${(basisPoints / 100).toLocaleString('fr-FR', { maximumFractionDigits: 2 })} %`;

export const taxText = (ratePcm: number): string => `${(ratePcm / 1000).toLocaleString('fr-FR', { maximumFractionDigits: 3 })} %`;

export const initials = (name: string): string =>
  name
    .split(/\s+/)
    .filter((word) => word !== '')
    .slice(0, 2)
    .map((word) => word.charAt(0).toUpperCase())
    .join('');

export const matches = (query: string, ...values: readonly string[]): boolean => {
  const needle = query.trim().toLocaleLowerCase('fr');
  return needle === '' || values.some((value) => value.toLocaleLowerCase('fr').includes(needle));
};
