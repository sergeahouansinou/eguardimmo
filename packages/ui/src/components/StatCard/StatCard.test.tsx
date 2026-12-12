import { render, screen } from '@testing-library/react';
import { Wallet } from 'lucide-react';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { StatCard } from './StatCard';

describe('StatCard', () => {
  it('nomme la section par son libellé et affiche la valeur', () => {
    render(
      <StatCard label="Impayés" value="1 120 €" icon={Wallet} tone="danger">
        <span>3 locataires</span>
      </StatCard>,
    );
    const card = screen.getByRole('region', { name: 'Impayés' });
    expect(card.textContent).toContain('3 locataires');
    expect(screen.getByText('1 120 €').className).toContain('text-fg-danger');
  });

  it('tient sur deux lignes en version compacte : libellé, puis valeur et détail côte à côte', () => {
    render(
      <StatCard compact label="Impayés" value="1 120 €" tone="danger">
        <span>3 locataires</span>
      </StatCard>,
    );
    const card = screen.getByRole('region', { name: 'Impayés' });
    expect(card.className).toContain('py-2');
    expect(card.children).toHaveLength(2);
    const second = card.children[1];
    expect(second?.textContent).toBe('1 120 €3 locataires');
    expect(screen.getByText('1 120 €').className).toContain('text-[17px]');
    expect(screen.getByText('1 120 €').className).toContain('text-fg-danger');
    expect(screen.getByText('3 locataires').parentElement?.className).toContain('truncate');
  });

  it('garde la valeur et le détail sur des lignes séparées par défaut', () => {
    render(
      <StatCard label="Impayés" value="1 120 €">
        <span>3 locataires</span>
      </StatCard>,
    );
    const card = screen.getByRole('region', { name: 'Impayés' });
    expect(card.children).toHaveLength(3);
    expect(screen.getByText('1 120 €').className).toContain('text-[22px]');
  });

  it('n’a aucune violation axe en version compacte', async () => {
    const { container } = render(<StatCard compact label="Taux d'occupation" value="91 %"><span>13 lots sur 14</span></StatCard>);
    await expectNoA11yViolations(container);
  });

  it('n’a aucune violation axe', async () => {
    const { container } = render(<StatCard label="Taux d'occupation" value="91 %" />);
    await expectNoA11yViolations(container);
  });
});
