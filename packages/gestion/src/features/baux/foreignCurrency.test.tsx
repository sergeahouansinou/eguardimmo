import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { FROZEN_NOW, at, norm, renderLot } from '../../../test/lots';
import { AttestationApercuPage } from '../courriers/AttestationApercuPage';
import { CourrierFormPage } from '../courriers/CourrierFormPage';
import { BailDetailPage } from './BailDetailPage';
import { BailEcheancierPage } from './BailEcheancierPage';
import { BailFormPage } from './BailFormPage';
import { BailSortiePage } from './BailSortiePage';
import { BauxPage } from './BauxPage';
import { ReviseRentDialog } from './ReviseRentDialog';
import { demoLeases } from './demo';
import { createDemoBauxSource } from './source';

vi.mock('./demo', async (importOriginal) => {
  const actual = await importOriginal<typeof import('./demo')>();
  const foreign: Record<string, { rent: number; charges: number; deposit: number; balance: number }> = {
    'apt-a1': { rent: 150000, charges: 25000, deposit: 300000, balance: -175000 },
    'studio-b3': { rent: 100000, charges: 10000, deposit: 200000, balance: 0 },
  };
  return {
    ...actual,
    demoLeases: actual.demoLeases.map((lease) => {
      const amounts = foreign[lease.id];
      return amounts ? { ...lease, ...amounts, currency: 'XOF' as const } : lease;
    }),
    demoAttestations: actual.demoAttestations.map((attestation) => ({ ...attestation, currency: 'XOF' as const })),
  };
});

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(FROZEN_NOW);
});
afterEach(() => {
  vi.useRealTimers();
});

const REFUSAL = 'Ce bail est tenu en XOF : seuls les baux en euros peuvent être modifiés ou révisés pour le moment.';
const dataRows = (table: HTMLElement) => within(table).getAllByRole('row').slice(1);
const page = () => norm(document.body.textContent);

const captureCsv = () => {
  const blobs: Blob[] = [];
  URL.createObjectURL = vi.fn((blob: Blob) => { blobs.push(blob); return 'blob:baux'; });
  URL.revokeObjectURL = vi.fn();
  return async () => norm(await blobs[0]?.text());
};

describe('liste des baux à deux devises', () => {
  it('totalise chaque devise séparément', async () => {
    renderLot(<BauxPage />);
    await screen.findByRole('table', { name: 'Baux' });
    expect(page()).toContain('9 baux en cours. Révisions, fins de bail et dettes au même endroit.');
    expect(page()).toContain('7 340 € · 285 000 F CFA par mois');
    expect(page()).toContain('175 000 F CFA');
  });

  it('exporte chaque montant dans la devise de son bail', async () => {
    const csv = captureCsv();
    renderLot(<BauxPage />);
    await screen.findByRole('table', { name: 'Baux' });
    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));
    const text = await csv();
    expect(text).toContain('150 000 F CFA');
    expect(text).toContain('25 000 F CFA');
    expect(text).toContain('1 900 €');
    expect(text).not.toContain('1 500 €');
  });

  it('trie par loyer sans comparer des montants de devises différentes', async () => {
    renderLot(<BauxPage />);
    await screen.findByRole('table', { name: 'Baux' });
    await userEvent.click(screen.getByRole('combobox', { name: /^Tri/ }));
    await userEvent.click(await screen.findByRole('option', { name: 'Tri : loyer décroissant' }));
    const rows = dataRows(screen.getByRole('table', { name: 'Baux' }));
    expect(norm(at(rows, 0).textContent)).toContain('Villa RDC');
    expect(norm(at(rows, 7).textContent)).toContain('150 000 F CFA');
    expect(norm(at(rows, 8).textContent)).toContain('100 000 F CFA');
  });
});

describe('écrans d’un bail XOF', () => {
  it('affiche la fiche et ses dernières échéances en francs CFA', async () => {
    const { container } = renderLot(<BailDetailPage id="apt-a1" />);
    await screen.findByRole('table', { name: 'Dernières échéances' });
    expect(page()).toContain('175 000 F CFA d’impayé sur ce bail.');
    expect(page()).toContain('150 000 F CFA de loyer et 25 000 F CFA de provisions');
    expect(page()).toContain('300 000 F CFA');
    expect(page()).not.toContain('€ de charges');
    expect(page()).toContain(REFUSAL);
    expect(screen.queryByRole('link', { name: 'Modifier' })).toBeNull();
    await expectNoA11yViolations(container);
  });

  it('affiche et exporte l’échéancier en francs CFA', async () => {
    const csv = captureCsv();
    renderLot(<BailEcheancierPage id="apt-a1" />);
    const table = await screen.findByRole('table', { name: 'Échéances du bail' });
    expect(norm(table.textContent)).toContain('175 000 F CFA');
    expect(norm(table.textContent)).not.toContain('€');
    await userEvent.click(screen.getByRole('button', { name: 'Exporter' }));
    const text = await csv();
    expect(text).toContain('175 000 F CFA');
    expect(text).not.toContain('€');
  });

  it('calcule le décompte de sortie dans la devise du bail', async () => {
    renderLot(<BailSortiePage id="studio-b3" />);
    await screen.findByRole('table', { name: 'Réparations' });
    expect(page()).toContain('200 000 F CFA');
    expect(page()).toContain('9 000 F CFA');
    expect(page()).toContain('187 800 F CFA');
    expect(page()).not.toContain('€');
  });

  it('affiche l’attestation de restitution dans la devise du bail', async () => {
    renderLot(<AttestationApercuPage id="at-2023-0018" />);
    await screen.findByRole('heading', { name: 'Attestation AT-2023-0018' });
    expect(page()).toContain('69 000 F CFA');
    expect(page()).toContain('57 600 F CFA');
    expect(page()).not.toContain('€');
  });
});

describe('saisie refusée sur un bail XOF', () => {
  it('désactive la modification et la révision dans la liste, mais pas sur un bail en euros', async () => {
    renderLot(<BauxPage />);
    await screen.findByRole('table', { name: 'Baux' });
    await userEvent.click(screen.getByRole('button', { name: 'Plus d’actions, bail BL-2023-0007' }));
    for (const name of ['Modifier (baux en euros uniquement)', 'Réviser le loyer (baux en euros uniquement)']) {
      expect((await screen.findByRole('menuitem', { name })).getAttribute('aria-disabled')).toBe('true');
    }
    await userEvent.keyboard('{Escape}');
    await userEvent.click(screen.getByRole('button', { name: 'Plus d’actions, bail BL-2024-0009' }));
    for (const name of ['Modifier', 'Réviser le loyer']) {
      expect((await screen.findByRole('menuitem', { name })).getAttribute('aria-disabled')).not.toBe('true');
    }
  });

  it('refuse le formulaire ouvert par son adresse, sans champ pré-rempli', async () => {
    renderLot(<BailFormPage id="apt-a1" />);
    expect(await screen.findByRole('heading', { name: 'Modification indisponible' })).toBeTruthy();
    expect(page()).toContain(REFUSAL);
    expect(screen.queryByRole('textbox')).toBeNull();
    expect(screen.queryByRole('button', { name: 'Suivant' })).toBeNull();
  });

  it('n’ouvre aucun champ de révision', async () => {
    const lease = demoLeases.find((entry) => entry.id === 'apt-a1');
    if (!lease) throw new Error('bail de démonstration absent');
    renderLot(<ReviseRentDialog lease={lease} onClose={vi.fn()} />);
    const dialog = await screen.findByRole('dialog');
    expect(norm(dialog.textContent)).toContain('loyer actuel 150 000 F CFA hors charges');
    expect(norm(dialog.textContent)).toContain(REFUSAL);
    expect(within(dialog).queryByRole('textbox')).toBeNull();
    expect(within(dialog).queryByRole('button', { name: 'Réviser le loyer' })).toBeNull();
  });

  it('est refusée aussi par la source de données, qui ne change rien', async () => {
    const source = createDemoBauxSource();
    const before = await source.leases();
    await expect(source.reviseRent('apt-a1', '160000')).rejects.toThrow(REFUSAL);
    await expect(source.updateLease('apt-a1', {})).rejects.toThrow(REFUSAL);
    expect(await source.leases()).toEqual(before);
  });

  it('ne pré-remplit pas le montant dû d’un courrier et reprend le solde en francs CFA', async () => {
    const { container } = renderLot(<CourrierFormPage />, { search: 'modele=relance-de-loyer-impaye&locataire=koffi-adjovi' });
    await screen.findByDisplayValue('Relance, loyer de Novembre 2026 impayé');
    const amount = screen.getByLabelText<HTMLInputElement>('Montant dû');
    expect(amount.disabled).toBe(true);
    expect(amount.value).toBe('');
    const message = norm(screen.getByLabelText<HTMLTextAreaElement>('Message *').value);
    expect(message).toContain('175 000 F CFA');
    expect(message).not.toContain('€');
    await expectNoA11yViolations(container);
  });
});
