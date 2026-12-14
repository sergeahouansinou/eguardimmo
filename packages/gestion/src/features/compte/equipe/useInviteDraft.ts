'use client';

import { useState } from 'react';
import { pushFlash } from '../../outils/kit';
import { isPlanLimitError } from '../../orgapi/planLimit';
import { teamErrorMessage } from './errors';
import { inviteSchema } from './schemas';
import type { InvitableRole } from './schemas';
import { useInviteMember } from './source';

export interface InviteDraft {
  firstName: string;
  lastName: string;
  email: string;
  role: InvitableRole;
  message: string;
}

export const REQUIRED_TOTAL = 4;

export function filledRequired(draft: Pick<InviteDraft, 'firstName' | 'lastName' | 'email' | 'role'>): number {
  return [draft.firstName, draft.lastName, draft.email, draft.role].filter((value) => value.trim() !== '').length;
}

export function requiredFieldsMessage(draft: Pick<InviteDraft, 'firstName' | 'lastName' | 'email' | 'role'>): string {
  const filled = filledRequired(draft);
  return `${String(filled)} ${filled > 1 ? 'champs obligatoires' : 'champ obligatoire'} sur ${String(REQUIRED_TOTAL)} ${filled > 1 ? 'remplis' : 'rempli'}`;
}

const INITIAL: InviteDraft = { firstName: '', lastName: '', email: '', role: 'comptable', message: '' };

export function useInviteDraft(navigate: (path: string) => void) {
  const invite = useInviteMember();
  const [draft, setDraft] = useState(INITIAL);
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [failure, setFailure] = useState<string | null>(null);
  const [planError, setPlanError] = useState<unknown>(null);
  const set = (patch: Partial<InviteDraft>) => {
    setDraft((previous) => ({ ...previous, ...patch }));
    setErrors({});
  };

  const submit = () => {
    const parsed = inviteSchema.safeParse({ ...draft, scope: { type: 'all' } });
    if (!parsed.success) {
      const next: Record<string, string> = {};
      for (const issue of parsed.error.issues) next[String(issue.path[0] ?? 'form')] ??= issue.message;
      setErrors(next);
      return;
    }
    setFailure(null);
    setPlanError(null);
    invite.mutate(parsed.data, {
      onSuccess: (member) => {
        pushFlash(`Invitation envoyée à ${member.email}.`);
        navigate('/equipe');
      },
      onError: (error) => {
        if (isPlanLimitError(error)) {
          setPlanError(error);
          return;
        }
        setFailure(teamErrorMessage(error, "L'invitation n'a pas pu être envoyée. Réessayez."));
      },
    });
  };

  return { draft, set, errors, failure, planError, submit, pending: invite.isPending };
}
