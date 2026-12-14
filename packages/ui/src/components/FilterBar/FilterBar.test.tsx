import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Wallet } from 'lucide-react';
import { useState } from 'react';
import { describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { ColumnsMenu } from './ColumnsMenu';
import { FilterBar } from './FilterBar';
import { FilterButton } from './FilterButton';
import { FilterOptions } from './FilterOptions';
import { FilterTokens } from './FilterTokens';
import { ListSearch } from './ListSearch';

const FIELDS = [{ value: 'all', label: 'Tout' }, { value: 'tenant', label: 'Locataire' }];

function Demo({ onField }: { onField: (field: string) => void }) {
  const [query, setQuery] = useState('');
  const [states, setStates] = useState<string[]>([]);
  const [columns, setColumns] = useState(['tenant', 'due']);
  return (
    <>
      <FilterBar summary="3 dossiers">
        <ListSearch label="Rechercher un dossier" placeholder="Nom, lot…" value={query} onChange={setQuery} fields={FIELDS} field="all" onFieldChange={onField} />
        <FilterButton label="Ancienneté" icon={Wallet} count={states.length} onClear={() => { setStates([]); }}>
          <FilterOptions label="Tranche" options={[{ value: 'm30', label: 'Plus de 30 jours', count: 2 }, { value: 'm60', label: 'Plus de 60 jours' }]} selected={states} onChange={setStates} />
        </FilterButton>
        <ColumnsMenu columns={[{ value: 'tenant', label: 'Locataire', locked: true }, { value: 'due', label: 'Reste dû' }]} visible={columns} onChange={setColumns} />
      </FilterBar>
      <FilterTokens
        tokens={states.map((state) => ({ id: state, label: 'Ancienneté', value: state, onRemove: () => { setStates(states.filter((other) => other !== state)); } }))}
        onClearAll={() => { setStates([]); }}
      />
      <output>{`${query}|${columns.join(',')}`}</output>
    </>
  );
}

describe('barre de filtres', () => {
  it('recherche, change de champ, filtre et retire un filtre', async () => {
    const user = userEvent.setup();
    const onField = vi.fn();
    const { container } = render(<Demo onField={onField} />);
    expect(screen.getByText('3 dossiers').getAttribute('role')).toBe('status');
    const search = screen.getByRole('searchbox', { name: 'Rechercher un dossier' });
    expect(search.getAttribute('placeholder')).toBe('Nom, lot…');
    await user.type(search, 'roux');
    await user.click(screen.getByRole('button', { name: /Dans : Tout/ }));
    await user.click(await screen.findByRole('menuitemradio', { name: 'Locataire' }));
    expect(onField).toHaveBeenCalledWith('tenant');
    await expectNoA11yViolations(container);

    await user.click(screen.getByRole('button', { name: 'Ancienneté' }));
    const panel = screen.getByRole('dialog', { name: 'Ancienneté' });
    await user.click(within(panel).getByRole('checkbox', { name: 'Plus de 30 jours' }));
    await user.click(within(panel).getByRole('button', { name: 'Fermer' }));
    expect(screen.getByRole('button', { name: 'Ancienneté, 1 actifs' })).toBeTruthy();

    const tokens = screen.getByRole('region', { name: 'Filtres actifs' });
    await user.click(within(tokens).getByRole('button', { name: 'Retirer le filtre Ancienneté' }));
    expect(screen.queryByRole('region', { name: 'Filtres actifs' })).toBeNull();
    expect(screen.getByRole('button', { name: 'Ancienneté' })).toBeTruthy();
  });

  it('masque une colonne sans pouvoir masquer une colonne verrouillée', async () => {
    const user = userEvent.setup();
    render(<Demo onField={vi.fn()} />);
    await user.click(screen.getByRole('button', { name: 'Colonnes affichées' }));
    expect(screen.getByRole('checkbox', { name: 'Locataire' })).toHaveProperty('disabled', true);
    await user.click(screen.getByRole('checkbox', { name: 'Reste dû' }));
    expect(screen.getByText('|tenant')).toBeTruthy();
  });
});
