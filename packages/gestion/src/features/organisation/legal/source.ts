'use client';

import { MissingSourceError, createSourceContext } from '../../locataires/kit/sourceContext';
import type { LegalIdentity, LegalIdentityInput, LegalIdentityState, LegalPermissions, ProfessionalCard } from './model';

export interface LegalIdentitySource {
  readonly permissions: LegalPermissions;
  load: () => Promise<LegalIdentityState>;
  professionalCard: () => Promise<ProfessionalCard | null>;
  save: (input: LegalIdentityInput) => Promise<LegalIdentity>;
  uploadLogo: (file: File) => Promise<void>;
  removeLogo: () => Promise<void>;
}

const context = createSourceContext<LegalIdentitySource>('Identité légale', () => {
  throw new MissingSourceError('Identité légale');
});

export const LegalIdentitySourceProvider = context.SourceProvider;
export const useLegalIdentitySource = context.useSource;
