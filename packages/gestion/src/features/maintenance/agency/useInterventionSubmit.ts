import { useRef, useState } from 'react';
import { errorMessage, noticeAfterNavigation, useGestionNavigation } from '../../locataires/kit';
import { stableKey } from '../dialogs/common';
import { useMaintenanceMutation } from '../hooks';
import type { CreateInput, Intervention, Responsibility } from '../model';
import { maintenancePaths } from '../paths';

export interface InterventionDraft extends Omit<CreateInput, 'idempotencyKey'> {
  dueOn: string;
  amount: string;
  supplierId: string;
  responsibility: Responsibility;
  photos: readonly File[];
  request: Intervention | null;
}

export function useInterventionSubmit() {
  const { push } = useGestionNavigation();
  const create = useMaintenanceMutation((source, input: CreateInput) => source.create(input));
  const complete = useMaintenanceMutation(async (source, { id, draft }: { id: string; draft: InterventionDraft }) => {
    if (draft.request === null && draft.dueOn === '' && draft.amount.trim() === '' && draft.supplierId === '') return;
    const reported = await source.intervention(id);
    await source.qualify(id, {
      lockVersion: reported.lockVersion,
      priority: draft.priority,
      responsibility: draft.responsibility,
      natureTermId: draft.natureTermId,
      dueOn: draft.dueOn,
      estimatedAmount: draft.amount,
      currency: reported.currency,
    });
    if (draft.supplierId === '') return;
    const qualified = await source.intervention(id);
    await source.assign(id, qualified.lockVersion, draft.supplierId);
  });
  const upload = useMaintenanceMutation((source, input: { id: string; file: File }) => source.uploadFile(input.id, { file: input.file, kind: 'photo_before', visibleToOwner: false, visibleToTenant: false }));
  const attempt = useRef<{ signature: string; key: string } | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [failure, setFailure] = useState<string | null>(null);

  const submit = async (draft: InterventionDraft) => {
    setFailure(null);
    setSubmitting(true);
    try {
      const { unitId, natureTermId, title, description, room, availability, priority, request } = draft;
      const signature = JSON.stringify([unitId, natureTermId, title, description, room, availability, priority]);
      const id = request?.id ?? (await create.mutateAsync({ idempotencyKey: stableKey(attempt, signature), unitId, natureTermId, title, description, room, availability, priority })).id;
      const problems: string[] = [];
      try {
        await complete.mutateAsync({ id, draft });
      } catch (error) {
        if (request !== null) throw error;
        problems.push(`Qualification incomplète : ${errorMessage(error)}`);
      }
      const refused: string[] = [];
      for (const photo of draft.photos) {
        try {
          await upload.mutateAsync({ id, file: photo });
        } catch {
          refused.push(photo.name);
        }
      }
      if (refused.length > 0) problems.push(`Photos non ajoutées : ${refused.join(', ')}.`);
      const done = request === null ? 'Intervention créée' : 'Demande reprise';
      noticeAfterNavigation(problems.length === 0 ? { title: done } : { tone: 'warning', title: done, description: `${problems.join(' ')} Complétez depuis la fiche.` });
      push(maintenancePaths.intervention(id));
    } catch (error) {
      setFailure(errorMessage(error));
    } finally {
      setSubmitting(false);
    }
  };

  return { submit, submitting, failure };
}
