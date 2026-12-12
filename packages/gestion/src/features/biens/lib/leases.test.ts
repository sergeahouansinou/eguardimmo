import { describe, expect, it } from 'vitest';
import { leaseIdOf } from './leases';

describe('leaseIdOf', () => {
  it('extrait l’identifiant d’un lien de bail', () => {
    expect(leaseIdOf('/baux/01935b60-0000')).toBe('01935b60-0000');
  });

  it('refuse un lien sans identifiant', () => {
    expect(leaseIdOf('/baux')).toBeNull();
    expect(leaseIdOf('/baux/')).toBeNull();
    expect(leaseIdOf('/locataires/x')).toBeNull();
  });
});
