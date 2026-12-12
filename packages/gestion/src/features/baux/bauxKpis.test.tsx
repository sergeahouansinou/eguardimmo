import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { FROZEN_NOW, norm, renderLot } from '../../../test/lots';
import { BauxPage } from './BauxPage';
import { debtTotal, endsWithinSixMonths, hasDebt, needsRevision } from './leaseRules';

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(FROZEN_NOW);
});
afterEach(() => {
  vi.useRealTimers();
});

const dataRows = (table: HTMLElement) => within(table).getAllByRole('row').slice(1);
const kpi = (name: string) => norm(screen.getByRole('region', { name }).textContent);

describe('indicateurs de la liste des baux', () => {
  it('compte les baux en cours, les révisions, les fins de bail et les dettes', async () => {
    renderLot(<BauxPage />);
    await screen.findByRole('table', { name: 'Baux' });
    expect(kpi('Baux en cours')).toBe('Baux en cours96 vides, 3 meublés, 8 890 € par mois');
    expect(kpi('Révisions de loyer à faire')).toContain('1');
    expect(kpi('Fins de bail sous 6 mois')).toContain('3');
    expect(kpi('Fins de bail sous 6 mois')).toContain('Ibrahim Yao');
    expect(kpi('Baux avec dette')).toContain('3');
    expect(kpi('Baux avec dette')).toContain('1 120 € au total');
  });

  it('ouvre l’onglet des loyers à réviser depuis l’indicateur', async () => {
    renderLot(<BauxPage />);
    await screen.findByRole('table', { name: 'Baux' });
    await userEvent.click(within(screen.getByRole('region', { name: 'Révisions de loyer à faire' })).getByRole('button', { name: 'Réviser' }));
    const rows = dataRows(screen.getByRole('table', { name: 'Baux' }));
    expect(rows).toHaveLength(1);
    expect(norm(rows[0]?.textContent)).toContain('BL-2025-0002');
    expect(screen.getByRole('tab', { name: /À réviser/ }).getAttribute('aria-selected')).toBe('true');
  });

  it('filtre la liste par loyer en retard et par préavis', async () => {
    renderLot(<BauxPage />);
    await screen.findByRole('table', { name: 'Baux' });
    expect(screen.getByRole('tab', { name: /En cours/ }).textContent).toContain('9');
    await userEvent.click(screen.getByRole('tab', { name: /Loyer en retard/ }));
    expect(dataRows(screen.getByRole('table', { name: 'Baux' })).map((row) => /BL-\d{4}-\d{4}/.exec(norm(row.textContent))?.[0]).sort()).toEqual(['BL-2023-0007', 'BL-2025-0002', 'BL-2025-0014']);
    await userEvent.click(screen.getByRole('tab', { name: /Préavis/ }));
    expect(dataRows(screen.getByRole('table', { name: 'Baux' })).map((row) => /BL-\d{4}-\d{4}/.exec(norm(row.textContent))?.[0]).sort()).toEqual(['BL-2024-0013', 'BL-2025-0002']);
  });
});

describe('règles des indicateurs', () => {
  const base = { status: 'en_cours' as const, archived: false, nextRevision: null, unsupported: undefined, end: '2027-05-13', balance: 0, currency: 'EUR' as const };
  const today = '2026-11-13';

  it('retient la révision au plus tard 60 jours après aujourd’hui', () => {
    expect(needsRevision({ ...base, nextRevision: '2027-01-12' }, today)).toBe(true);
    expect(needsRevision({ ...base, nextRevision: '2027-01-13' }, today)).toBe(false);
    expect(needsRevision({ ...base, status: 'termine', nextRevision: '2027-01-01' }, today)).toBe(false);
  });

  it('retient la fin de bail dans les six mois, bornes comprises', () => {
    expect(endsWithinSixMonths({ ...base, end: '2027-05-13' }, today)).toBe(true);
    expect(endsWithinSixMonths({ ...base, end: '2027-05-14' }, today)).toBe(false);
    expect(endsWithinSixMonths({ ...base, end: '2026-11-12' }, today)).toBe(false);
  });

  it('totalise la dette par devise', () => {
    expect(hasDebt({ ...base, balance: -100 })).toBe(true);
    expect(hasDebt({ ...base, balance: 0 })).toBe(false);
    expect(norm(debtTotal([{ currency: 'EUR', balance: -85000 }, { currency: 'EUR', balance: -6000 }]))).toBe('910 €');
  });
});
