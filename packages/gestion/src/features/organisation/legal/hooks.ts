'use client';

import { useAfterHydration } from '@eguardimmo/shell';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import type { LegalIdentityInput } from './model';
import { useLegalIdentitySource } from './source';

export const LEGAL_ROOT = ['gestion', 'legal-identity'] as const;

export const useLegalPermissions = () => useLegalIdentitySource().permissions;

export function useLegalIdentity() {
  const source = useLegalIdentitySource();
  const query = useQuery({ queryKey: LEGAL_ROOT, queryFn: () => source.load(), retry: false });
  const settled = useAfterHydration(query);
  return { ...settled, error: settled.isError ? query.error : null };
}

export function useProfessionalCard() {
  const source = useLegalIdentitySource();
  return useQuery({ queryKey: [...LEGAL_ROOT, 'professional-card'], queryFn: () => source.professionalCard(), retry: false });
}

export function useLogoMutations() {
  const source = useLegalIdentitySource();
  const client = useQueryClient();
  const onSuccess = () => client.invalidateQueries({ queryKey: LEGAL_ROOT });
  return {
    upload: useMutation({ mutationFn: (file: File) => source.uploadLogo(file), onSuccess }),
    remove: useMutation({ mutationFn: () => source.removeLogo(), onSuccess }),
  };
}

export function useSaveLegalIdentity() {
  const source = useLegalIdentitySource();
  const client = useQueryClient();
  return useMutation({
    mutationFn: (input: LegalIdentityInput) => source.save(input),
    onSuccess: () => client.invalidateQueries({ queryKey: LEGAL_ROOT }),
  });
}
