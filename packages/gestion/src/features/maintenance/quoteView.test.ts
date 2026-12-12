import { describe, expect, it } from 'vitest';
import type { Approval, Money } from './model';
import { approvalOfQuote, ceilingExcess, isAwaitingDecision, responseHours } from './quoteView';

const eur = (amount: number): Money => ({ amount, currency: 'EUR' });
const approval = (overrides: Partial<Approval>): Approval => ({
  id: 'a1',
  quoteId: 'q1',
  amount: eur(38000),
  ceilingAmount: eur(30000),
  status: 'pending',
  requestedAt: '2026-11-13T10:00:00+00:00',
  decideBefore: '2026-11-15T10:00:00+00:00',
  decidedAt: null,
  decidedVia: null,
  comment: null,
  proofFileId: null,
  lockVersion: 1,
  ...overrides,
});

describe('devis et plafond', () => {
  it('calcule le dépassement du plafond en unités mineures', () => {
    expect(ceilingExcess(eur(38000), eur(30000))).toEqual(eur(8000));
  });

  it('ne signale rien sous le plafond, à égalité, sans plafond ou en devises différentes', () => {
    expect(ceilingExcess(eur(30000), eur(30000))).toBeNull();
    expect(ceilingExcess(eur(20000), eur(30000))).toBeNull();
    expect(ceilingExcess(eur(38000), null)).toBeNull();
    expect(ceilingExcess(eur(38000), { amount: 30000, currency: 'XOF' })).toBeNull();
  });

  it('exprime le délai de réponse en heures', () => {
    expect(responseHours(approval({}))).toBe(48);
    expect(responseHours(approval({ decideBefore: '2026-11-14T16:00:00+00:00' }))).toBe(30);
  });

  it('retrouve la dernière demande non retirée d’un devis', () => {
    const withdrawn = approval({ id: 'a2', status: 'withdrawn' });
    const current = approval({ id: 'a3' });
    expect(approvalOfQuote([approval({ id: 'a1' }), current, withdrawn], 'q1')?.id).toBe('a3');
    expect(approvalOfQuote([current], 'autre')).toBeUndefined();
  });

  it('considère reçu et soumis comme en attente de décision', () => {
    expect(isAwaitingDecision({ status: 'received' })).toBe(true);
    expect(isAwaitingDecision({ status: 'submitted' })).toBe(true);
    expect(isAwaitingDecision({ status: 'accepted' })).toBe(false);
  });
});
