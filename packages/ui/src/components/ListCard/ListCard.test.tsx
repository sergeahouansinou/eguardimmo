import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { useState } from 'react';
import { describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { ExportButton } from '../ExportButton/ExportButton';
import { ExportDialog } from '../ExportDialog/ExportDialog';
import { SelectionBar } from '../SelectionBar/SelectionBar';
import { EntityCell } from '../Table/EntityCell';
import { SelectAllCell, SelectCell, useSelection } from '../Table/selection';
import { SortHeaderCell } from '../Table/SortHeaderCell';
import { Table, TableBody, TableHead, TableRow } from '../Table/Table';
import { ListCard, ListTabs } from './ListCard';
import { ListFooter } from './ListFooter';

const IDS = ['a', 'b'];

function List({ onSort }: { onSort: () => void }) {
  const [tab, setTab] = useState('debts');
  const selection = useSelection(IDS);
  return (
    <ListCard aria-label="Dossiers">
      <ListTabs label="Vues" tabs={[{ value: 'debts', label: 'Dettes en cours', count: 3 }, { value: 'closed', label: 'Clos' }]} value={tab} onValueChange={setTab}>
        <SelectionBar count={selection.selectedIds.length} summary="Total : 10 €" onClear={selection.clear}>
          <button type="button">Relancer</button>
        </SelectionBar>
        <Table density="list">
          <TableHead>
            <TableRow>
              <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
              <SortHeaderCell sort="desc" onSort={onSort}>Locataire</SortHeaderCell>
            </TableRow>
          </TableHead>
          <TableBody>
            {IDS.map((id) => (
              <TableRow key={id} selected={selection.isSelected(id)}>
                <SelectCell checked={selection.isSelected(id)} onToggle={() => { selection.toggle(id); }} label={`Sélectionner ${id}`} />
                <td>
                  <EntityCell title={`Locataire ${id}`} subtitle="Apt 12" />
                </td>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </ListTabs>
    </ListCard>
  );
}

describe('liste à onglets avec sélection', () => {
  it('sélectionne une ligne puis toutes, et désélectionne', async () => {
    const user = userEvent.setup();
    const onSort = vi.fn();
    const { container } = render(<List onSort={onSort} />);
    expect(screen.getByRole('tab', { name: /Dettes en cours\s*3/ }).getAttribute('aria-selected')).toBe('true');
    expect(screen.queryByRole('region', { name: 'Actions groupées' })).toBeNull();

    await user.click(screen.getByRole('checkbox', { name: 'Sélectionner a' }));
    const bar = screen.getByRole('region', { name: 'Actions groupées' });
    expect(within(bar).getByRole('status').textContent).toBe('1 sélectionné');
    expect(screen.getByRole('checkbox', { name: 'Tout sélectionner' })).toHaveProperty('indeterminate', true);

    await user.click(screen.getByRole('checkbox', { name: 'Tout sélectionner' }));
    expect(within(bar).getByRole('status').textContent).toBe('2 sélectionnés');
    await expectNoA11yViolations(container);
    await user.click(within(bar).getByRole('button', { name: 'Désélectionner' }));
    expect(screen.queryByRole('region', { name: 'Actions groupées' })).toBeNull();
  });

  it('expose le sens du tri et le déclenche', async () => {
    const onSort = vi.fn();
    render(<List onSort={onSort} />);
    expect(screen.getByRole('columnheader', { name: 'Locataire' }).getAttribute('aria-sort')).toBe('descending');
    await userEvent.click(screen.getByRole('button', { name: 'Locataire' }));
    expect(onSort).toHaveBeenCalledOnce();
  });

  it('change d’onglet', async () => {
    render(<List onSort={vi.fn()} />);
    await userEvent.click(screen.getByRole('tab', { name: 'Clos' }));
    expect(screen.getByRole('tab', { name: 'Clos' }).getAttribute('aria-selected')).toBe('true');
  });
});

describe('ListFooter', () => {
  it('pagine et change le nombre de lignes', async () => {
    const user = userEvent.setup();
    const onNext = vi.fn();
    const onSize = vi.fn();
    const { container } = render(<ListFooter summary="Affichage de 1 à 25 sur 40" pageSize={25} onPageSizeChange={onSize} page={1} hasPrevious={false} hasNext onPrevious={vi.fn()} onNext={onNext} />);
    expect(screen.getByRole('button', { name: 'Page précédente' })).toHaveProperty('disabled', true);
    await user.click(screen.getByRole('button', { name: 'Page suivante' }));
    expect(onNext).toHaveBeenCalledOnce();
    await expectNoA11yViolations(container);
    await user.click(screen.getByRole('combobox', { name: /Lignes par page/ }));
    await user.click(await screen.findByRole('option', { name: '50' }));
    expect(onSize).toHaveBeenCalledWith(50);
  });
});

describe('ExportButton', () => {
  const formats = [
    { value: 'csv', label: 'CSV', description: 'Tableur' },
    { value: 'xlsx', label: 'Excel', description: 'Classeur' },
  ];

  it('exporte directement ou avec un format choisi', async () => {
    const user = userEvent.setup();
    const onExport = vi.fn();
    render(<ExportButton formats={formats} onExport={onExport} />);
    await user.click(screen.getByRole('button', { name: 'Exporter' }));
    expect(onExport).toHaveBeenLastCalledWith();
    await user.click(screen.getByRole('button', { name: 'Choisir le format d’export' }));
    await user.click(await screen.findByRole('menuitem', { name: 'Excel' }));
    expect(onExport).toHaveBeenLastCalledWith('xlsx');
  });

  it('n’offre pas de choix quand il n’y a qu’un format', () => {
    render(<ExportButton formats={formats.slice(0, 1)} onExport={vi.fn()} />);
    expect(screen.queryByRole('button', { name: 'Choisir le format d’export' })).toBeNull();
  });

  it('ouvre le dialogue sur le format choisi et affiche les options propres à l’écran', () => {
    const props = { onOpenChange: vi.fn(), title: 'Exporter', description: 'Le fichier reprend les filtres.', formats, scopes: [{ value: 'all', label: 'Toutes les lignes', count: 3 }], columns: [{ value: 'a', label: 'A' }], onExport: vi.fn() };
    const view = render(<ExportDialog {...props} open={false} />);
    view.rerender(
      <ExportDialog {...props} open initialFormat="xlsx">
        <p>Période du compte</p>
      </ExportDialog>,
    );
    expect(screen.getByRole('radio', { name: 'Excel' }).getAttribute('aria-checked')).toBe('true');
    expect(screen.getByText('Période du compte')).toBeTruthy();
  });
});
