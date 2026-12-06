import { describe, expect, it } from 'vitest';
import { norm } from '../../../test/lots';
import { demoLeases } from '../baux/demo';
import type { Lease } from '../baux/schemas';
import { amountEntryNotice, defaultVariables, variableOverrides } from './courrierVariables';
import { templateValues } from './fields';

const euro = demoLeases.find((lease) => lease.id === 'apt-a1');
if (!euro) throw new Error('bail de démonstration absent');
const tunisian: Lease = { ...euro, currency: 'TND', rent: 850500, charges: 45000, balance: -895500 };
const hidden: Lease = { ...euro, rent: 0, charges: 0, balance: 0, unsupported: 'La devise USD n’est pas prise en charge par ces écrans.' };
const values = (lease: Lease) => templateValues({ tenant: undefined, unit: undefined, lease });

describe('courriers et devise du bail', () => {
  it('écrit les montants avec la devise et les décimales du bail', () => {
    const rendered = values(tunisian);
    expect(norm(rendered.loyer)).toBe('895,500 TND');
    expect(norm(rendered['bail.loyer'])).toBe('850,500 TND');
    expect(norm(rendered['bail.charges'])).toBe('45 TND');
    expect(norm(rendered.montant_impaye)).toBe('895,500 TND');
  });

  it('ne laisse aucun montant saisi en euros remplacer le solde d’un bail hors euro', () => {
    expect(defaultVariables(tunisian, '2026-11-13').amountDue).toBe('');
    expect(variableOverrides({ amountDue: '850', dueDate: '' }, tunisian)).toEqual({});
    expect(amountEntryNotice(tunisian)).toContain('Bail tenu en TND');
  });

  it('conserve la saisie d’un montant pour un bail en euros ou sans bail', () => {
    expect(defaultVariables(euro, '2026-11-13').amountDue).toBe('850');
    expect(norm(variableOverrides({ amountDue: '850', dueDate: '' }, euro).montant_impaye)).toBe('850 €');
    expect(norm(variableOverrides({ amountDue: '850', dueDate: '' }).montant_impaye)).toBe('850 €');
    expect(amountEntryNotice(undefined)).toBeUndefined();
  });

  it('n’invente aucun montant pour un bail non affichable', () => {
    expect(values(hidden)).toMatchObject({ loyer: '', 'bail.loyer': '', 'bail.charges': '', montant_impaye: '', reference_bail: 'BL-2023-0007' });
    expect(defaultVariables(hidden, '2026-11-13').amountDue).toBe('');
    expect(amountEntryNotice(hidden)).toBe(hidden.unsupported);
  });
});
