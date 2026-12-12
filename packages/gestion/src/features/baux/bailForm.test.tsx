import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { FROZEN_NOW, norm, renderLot } from '../../../test/lots';
import { BailFormPage } from './BailFormPage';
import { progressLabel, requiredProgress } from './leaseFormProgress';

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(FROZEN_NOW);
});
afterEach(() => {
  vi.useRealTimers();
});

describe('formulaire de bail : planche de l’espace agence', () => {
  it('compte les champs obligatoires remplis au fil de la saisie', async () => {
    renderLot(<BailFormPage />, { search: 'bien=apt-b3&locataire=mariam-sy&debut=2027-04-01' });
    expect(await screen.findByText('5 champs obligatoires sur 8 remplis')).toBeTruthy();
    await userEvent.click(screen.getByRole('button', { name: 'Suivant' }));
    await userEvent.click(screen.getByRole('button', { name: 'Suivant' }));
    await userEvent.type(await screen.findByLabelText('Loyer hors charges (€) *'), '780');
    expect(await screen.findByText('6 champs obligatoires sur 8 remplis')).toBeTruthy();
    await userEvent.type(screen.getByLabelText('Provisions pour charges (€) *'), '70');
    await userEvent.type(screen.getByLabelText('Dépôt de garantie (€) *'), '780');
    expect(await screen.findByText('8 champs obligatoires sur 8 remplis')).toBeTruthy();
  });

  it('affiche le loyer charges comprises dans le récapitulatif', async () => {
    renderLot(<BailFormPage />, { search: 'bien=apt-b3&locataire=mariam-sy&debut=2027-04-01' });
    await userEvent.click(await screen.findByRole('button', { name: 'Suivant' }));
    await userEvent.click(screen.getByRole('button', { name: 'Suivant' }));
    expect(norm(screen.getByRole('group', { name: 'Récapitulatif' }).textContent)).toContain('Loyer charges comprises—');
    await userEvent.type(await screen.findByLabelText('Loyer hors charges (€) *'), '780');
    await userEvent.type(screen.getByLabelText('Provisions pour charges (€) *'), '70');
    const recap = norm(screen.getByRole('group', { name: 'Récapitulatif' }).textContent);
    expect(recap).toContain('Loyer780 €');
    expect(recap).toContain('Provisions70 €');
    expect(recap).toContain('Loyer charges comprises850 €');
  });

  it('prévient qu’un lot occupé ne peut être reloué qu’après l’état des lieux de sortie', async () => {
    renderLot(<BailFormPage />, { search: 'bien=apt-a1' });
    expect(await screen.findByText('Apt A1 est occupé jusqu’au 31/03/2029')).toBeTruthy();
    expect(screen.getByText('Le nouveau bail ne peut commencer qu’après l’état des lieux de sortie.')).toBeTruthy();
  });

  it('n’affiche pas d’alerte d’occupation tant qu’aucun lot n’est choisi', async () => {
    renderLot(<BailFormPage />);
    await screen.findByRole('combobox', { name: /^Lot/ });
    expect(screen.queryByText(/est occupé jusqu’au/)).toBeNull();
  });
});

describe('progression des champs obligatoires', () => {
  const empty = { unitId: '', tenantIds: [], start: '', durationMonths: '36', rent: '', charges: '', deposit: '', dueDay: '1' };

  it('compte une valeur par champ et accorde le libellé', () => {
    expect(requiredProgress(empty)).toEqual({ filled: 2, total: 8 });
    expect(requiredProgress({ ...empty, unitId: 'apt-a1', tenantIds: ['koffi-adjovi'], start: '2027-01-01', rent: '700', charges: '60', deposit: '700' })).toEqual({ filled: 8, total: 8 });
    expect(progressLabel({ filled: 1, total: 8 })).toBe('1 champ obligatoire sur 8 rempli');
    expect(progressLabel({ filled: 3, total: 8 })).toBe('3 champs obligatoires sur 8 remplis');
  });

  it('ne compte pas un champ blanc', () => {
    expect(requiredProgress({ ...empty, rent: '   ' }).filled).toBe(2);
  });
});
