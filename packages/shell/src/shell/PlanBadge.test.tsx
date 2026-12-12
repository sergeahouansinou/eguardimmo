import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../test/axe';
import { TestLink } from '../../test/render';
import type { ShellSubscription } from '../data/schemas';
import { PlanBadge } from './PlanBadge';

const essai: ShellSubscription = { code: 'free', name: 'Gratuit', status: 'trialing', trialEndsAt: '2026-12-27T10:00:00+00:00' };

function renderBadge(subscription: ShellSubscription) {
  return render(<PlanBadge subscription={subscription} href="/compte/abonnement" Link={TestLink} />);
}

describe('PlanBadge', () => {
  it('nomme la formule, la fin d’essai et mène à la page Abonnement', () => {
    renderBadge(essai);
    const link = screen.getByRole('link', { name: 'Formule Gratuit · essai jusqu’au 27 déc., changer de formule' });
    expect(link.getAttribute('href')).toBe('/compte/abonnement');
    expect(link.className).toContain('bg-action-subtle');
  });

  it('distingue une formule payante active, sans mention d’essai', () => {
    renderBadge({ code: 'gold', name: 'Gold', status: 'active', trialEndsAt: null });
    const link = screen.getByRole('link', { name: 'Formule Gold, changer de formule' });
    expect(link.className).toContain('bg-nav');
  });

  it('signale un paiement en attente et une formule terminée', () => {
    const { unmount } = renderBadge({ code: 'silver', name: 'Silver', status: 'past_due', trialEndsAt: null });
    expect(screen.getByRole('link', { name: 'Formule Silver · paiement en attente, changer de formule' }).className).toContain('bg-danger');
    unmount();
    renderBadge({ code: 'silver', name: 'Silver', status: 'ended', trialEndsAt: null });
    expect(screen.getByRole('link', { name: 'Formule Silver · terminée, changer de formule' }).className).toContain('bg-danger');
  });

  it('annonce une résiliation prévue', () => {
    renderBadge({ code: 'gold', name: 'Gold', status: 'cancelling', trialEndsAt: null });
    screen.getByRole('link', { name: 'Formule Gold · résiliation prévue, changer de formule' });
  });

  it('n’a aucune violation axe', async () => {
    const { container } = renderBadge(essai);
    await expectNoA11yViolations(container);
  });
});
