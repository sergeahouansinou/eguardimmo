'use client';

import { useState } from 'react';
import { pushFlash } from '../../outils/kit';
import { teamErrorMessage } from './errors';
import { MemberDialogs } from './MemberDialogs';
import type { DialogState } from './MemberDialogs';
import type { MemberAction } from './MemberTable';
import { fullName } from './rules';
import { ROLE_LABELS } from './schemas';
import type { Member } from './schemas';
import { useTeamActions } from './source';

export function useMemberDialogs() {
  const actions = useTeamActions();
  const [dialog, setDialog] = useState<DialogState>(null);
  const [error, setError] = useState<string | null>(null);

  const run = async (task: () => Promise<unknown>, message: string) => {
    setError(null);
    try {
      await task();
      pushFlash(message);
    } catch (failure) {
      setError(teamErrorMessage(failure, "L'opération a échoué. Réessayez."));
    }
    setDialog(null);
  };

  const onAction = (action: MemberAction, member: Member) => {
    const name = fullName(member);
    if (action === 'resend') void run(() => actions.resend.mutateAsync(member.id), `Invitation renvoyée à ${member.email}.`);
    else if (action === 'reactivate') void run(() => actions.reactivate.mutateAsync(member.id), `${name} est de nouveau actif.`);
    else setDialog({ kind: action, member });
  };

  const pending = [actions.remove, actions.cancelInvitation, actions.deactivate, actions.changeRole, actions.changeScope].some((mutation) => mutation.isPending);

  const dialogs = (
    <MemberDialogs
      dialog={dialog}
      pending={pending}
      onClose={() => { setDialog(null); }}
      onRemove={(member) => { void run(() => actions.remove.mutateAsync(member.id), `${fullName(member)} a été retiré du compte.`); }}
      onCancel={(member) => { void run(() => actions.cancelInvitation.mutateAsync(member.id), `Invitation de ${fullName(member)} annulée.`); }}
      onDeactivate={(member) => { void run(() => actions.deactivate.mutateAsync(member.id), `${fullName(member)} a été désactivé.`); }}
      onRole={(member, role) => { void run(() => actions.changeRole.mutateAsync({ id: member.id, role }), `Rôle de ${fullName(member)} : ${ROLE_LABELS[role]}.`); }}
      onScope={(member) => { void run(() => actions.changeScope.mutateAsync({ id: member.id, scope: { type: 'all' } }), `${fullName(member)} a accès à tous les biens.`); }}
    />
  );

  return { actions, run, onAction, error, dialogs };
}
