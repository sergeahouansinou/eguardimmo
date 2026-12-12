import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { ExportDialog } from './ExportDialog';

const props = {
  title: 'Exporter les locataires',
  description: 'Choisissez le format, les lignes et les colonnes.',
  formats: [
    { value: 'csv', label: 'CSV', description: 'Pour un autre logiciel' },
    { value: 'xls', label: 'Excel', description: 'Tableau modifiable', unavailableReason: 'Pas encore disponible' },
  ],
  scopes: [
    { value: 'filter', label: 'Les 3 locataires du filtre', count: 3 },
    { value: 'selection', label: 'Les locataires sélectionnés', count: 0 },
    { value: 'all', label: 'Tous les locataires (14)', count: 14 },
  ],
  columns: [
    { value: 'name', label: 'Locataire' },
    { value: 'unit', label: 'Logement' },
    { value: 'debt', label: 'Dette' },
  ],
};

function show(onExport = vi.fn()) {
  const view = render(<ExportDialog {...props} open onOpenChange={() => undefined} onExport={onExport} />);
  return { onExport, ...view };
}

describe('ExportDialog', () => {
  it('ne rend rien tant qu’il est fermé', () => {
    render(<ExportDialog {...props} open={false} onOpenChange={() => undefined} onExport={() => undefined} />);
    expect(screen.queryByRole('dialog')).toBeNull();
  });

  it('propose le premier format disponible, la première portée non vide et toutes les colonnes', async () => {
    show();
    const dialog = screen.getByRole('dialog', { name: props.title });
    expect(within(dialog).getByRole('radio', { name: 'CSV' }).getAttribute('aria-checked')).toBe('true');
    expect(within(dialog).getByRole('radio', { name: 'Excel' }).hasAttribute('disabled')).toBe(true);
    expect(within(dialog).getByText('Pas encore disponible')).toBeTruthy();
    expect(within(dialog).getByRole('radio', { name: 'Les 3 locataires du filtre' })).toHaveProperty('checked', true);
    expect(within(dialog).getByRole('radio', { name: 'Les locataires sélectionnés' })).toHaveProperty('disabled', true);
    expect(within(dialog).getAllByRole('checkbox').every((box) => (box as HTMLInputElement).checked)).toBe(true);
    expect(within(dialog).getByRole('button', { name: 'Exporter 3 lignes' })).toBeTruthy();
    await expectNoA11yViolations(dialog);
  });

  it('renvoie le choix : portée, colonnes dans l’ordre d’origine', async () => {
    const { onExport } = show();
    await userEvent.click(screen.getByRole('radio', { name: 'Tous les locataires (14)' }));
    await userEvent.click(screen.getByRole('checkbox', { name: 'Logement' }));
    expect(screen.getByRole('button', { name: 'Exporter 14 lignes' })).toBeTruthy();
    await userEvent.click(screen.getByRole('checkbox', { name: 'Logement' }));
    await userEvent.click(screen.getByRole('checkbox', { name: 'Locataire' }));
    await userEvent.click(screen.getByRole('checkbox', { name: 'Locataire' }));
    await userEvent.click(screen.getByRole('button', { name: 'Exporter 14 lignes' }));
    expect(onExport).toHaveBeenCalledWith({ format: 'csv', scope: 'all', columns: ['name', 'unit', 'debt'] });
  });

  it('exclut une colonne décochée', async () => {
    const { onExport } = show();
    await userEvent.click(screen.getByRole('checkbox', { name: 'Dette' }));
    await userEvent.click(screen.getByRole('button', { name: 'Exporter 3 lignes' }));
    expect(onExport).toHaveBeenCalledWith({ format: 'csv', scope: 'filter', columns: ['name', 'unit'] });
  });

  it('bloque l’export sans colonne', async () => {
    const { onExport } = show();
    for (const name of ['Locataire', 'Logement', 'Dette']) await userEvent.click(screen.getByRole('checkbox', { name }));
    expect(screen.getByRole('alert').textContent).toBe('Choisissez au moins une colonne.');
    expect(screen.getByRole('button', { name: 'Exporter 3 lignes' })).toHaveProperty('disabled', true);
    expect(onExport).not.toHaveBeenCalled();
  });

  it('accorde « ligne » au singulier', () => {
    render(<ExportDialog {...props} scopes={[{ value: 'one', label: 'Un locataire', count: 1 }]} open onOpenChange={() => undefined} onExport={() => undefined} />);
    expect(screen.getByRole('button', { name: 'Exporter 1 ligne' })).toBeTruthy();
  });

  it('ferme sans exporter sur « Annuler »', async () => {
    const onOpenChange = vi.fn();
    const onExport = vi.fn();
    render(<ExportDialog {...props} open onOpenChange={onOpenChange} onExport={onExport} />);
    await userEvent.click(screen.getByRole('button', { name: 'Annuler' }));
    expect(onOpenChange).toHaveBeenCalledWith(false);
    expect(onExport).not.toHaveBeenCalled();
  });
});
