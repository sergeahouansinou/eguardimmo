import { act, render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import { CollapsingHeader } from '../CollapsingHeader/CollapsingHeader';
import { KpiCard, KpiGrid } from '../KpiCard/KpiCard';
import { PageHeader } from './PageHeader';

afterEach(() => { vi.unstubAllGlobals(); });

describe('PageHeader', () => {
  it('rend le fil d’Ariane, le titre, le compteur, le sous-titre et les actions', async () => {
    const { container } = render(
      <PageHeader
        breadcrumb={[{ label: 'Finances', href: '/finances' }, { label: 'Impayés' }]}
        title="Impayés et dettes"
        count={0}
        subtitle="Les loyers échus."
        actions={<button type="button">Exporter</button>}
      />,
    );
    expect(screen.getByRole('heading', { level: 1, name: /Impayés et dettes\s*0/ })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Finances' }).getAttribute('href')).toBe('/finances');
    expect(screen.getByText('Les loyers échus.')).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Exporter' })).toBeTruthy();
    await expectNoA11yViolations(container);
  });
});

describe('KpiCard', () => {
  it('devient un bouton à bascule quand elle filtre, une région sinon', async () => {
    const onSelect = vi.fn();
    const { container } = render(
      <KpiGrid>
        <KpiCard label="Reste dû" value="1 260 €" detail="3 lots" tone="danger" action="Voir" selected={false} onSelect={onSelect} />
        <KpiCard label="Encaissé" value="980 €" />
      </KpiGrid>,
    );
    const card = screen.getByRole('button', { name: /Reste dû/ });
    expect(card.getAttribute('aria-pressed')).toBe('false');
    await userEvent.click(card);
    expect(onSelect).toHaveBeenCalledOnce();
    expect(screen.getByRole('region', { name: 'Encaissé' })).toBeTruthy();
    expect(screen.getByText('1 260 €').className).toContain('text-fg-danger');
    await expectNoA11yViolations(container);
  });
});

describe('CollapsingHeader', () => {
  it('ne montre la barre compacte qu’une fois l’en-tête passé sous la barre du haut', () => {
    let report: (entries: unknown[]) => void = () => undefined;
    const disconnect = vi.fn();
    vi.stubGlobal(
      'IntersectionObserver',
      class {
        constructor(callback: (entries: unknown[]) => void) { report = callback; }
        observe = vi.fn();
        disconnect = disconnect;
      },
    );
    const view = render(
      <CollapsingHeader header={<h1>Locataires</h1>} bar={<span>Barre compacte</span>}>
        <p>Liste</p>
      </CollapsingHeader>,
    );
    expect(screen.queryByText('Barre compacte')).toBeNull();
    act(() => { report([{ isIntersecting: false, boundingClientRect: { top: -10 } }]); });
    expect(screen.getByText('Barre compacte')).toBeTruthy();
    expect(view.container.firstElementChild?.className).toContain('--table-sticky-top');
    act(() => { report([{ isIntersecting: true, boundingClientRect: { top: 200 } }]); });
    expect(screen.queryByText('Barre compacte')).toBeNull();
    view.unmount();
    expect(disconnect).toHaveBeenCalled();
  });

  it('affiche le contenu sans observateur disponible', () => {
    vi.stubGlobal('IntersectionObserver', undefined);
    render(
      <CollapsingHeader header={<h1>Locataires</h1>} bar={<span>Barre compacte</span>}>
        <p>Liste</p>
      </CollapsingHeader>,
    );
    expect(screen.getByText('Liste')).toBeTruthy();
  });
});
