'use client';

import { Alert, Badge, Button, Dialog, DialogClose, DialogContent } from '@eguardimmo/ui';
import { useRef, useState } from 'react';
import { plural, reminderStatusLabel } from './debtLabels';
import type { ReminderBatch } from './debtModel';
import { useSendReminders } from './hooks';
import { errorMessage } from '../../locataires/kit';
import { RecoveryApiError } from './api/recoveryErrors';

export const MAX_REMINDER_TARGETS = 100;

export interface ReminderTarget {
  leaseId: string;
  partyId: string;
  name: string;
  leaseReference: string;
  hasAccount: boolean;
  remindedToday: boolean;
}

const targetKey = (target: { leaseId: string; partyId: string }): string => `${target.leaseId}|${target.partyId}`;

export function ReminderDialog({ targets, onClose, onSent }: { targets: readonly ReminderTarget[] | null; onClose: () => void; onSent?: () => void }) {
  const send = useSendReminders();
  const [done, setDone] = useState<{ targets: readonly ReminderTarget[]; batch: ReminderBatch } | null>(null);
  const attempt = useRef<{ fingerprint: string; key: string } | null>(null);

  const close = () => {
    if (send.isPending) return;
    send.reset();
    setDone(null);
    onClose();
  };

  const confirm = (chosen: readonly ReminderTarget[]) => {
    const fingerprint = chosen.map(targetKey).sort().join(',');
    if (attempt.current?.fingerprint !== fingerprint) attempt.current = { fingerprint, key: crypto.randomUUID() };
    send.mutate(
      { targets: chosen.map(({ leaseId, partyId }) => ({ leaseId, partyId })), key: attempt.current.key },
      {
        onSuccess: (batch) => {
          attempt.current = null;
          setDone({ targets: chosen, batch });
          onSent?.();
        },
        onError: (error) => {
          if (error instanceof RecoveryApiError && error.code === 'recovery_idempotency_key_reused') attempt.current = null;
        },
      },
    );
  };

  return (
    <Dialog open={targets !== null} onOpenChange={(open) => { if (!open) close(); }}>
      {targets === null ? null : done ? (
        <DialogContent title="Résultat de la relance" description={resultSummary(done.batch)} className="max-w-[520px]">
          <ul aria-label="Résultat par dossier" className="flex max-h-[50vh] flex-col overflow-y-auto px-4">
            {done.batch.results.map((result) => {
              const target = done.targets.find((candidate) => targetKey(candidate) === targetKey(result));
              const status = reminderStatusLabel[result.status];
              return (
                <li key={targetKey(result)} className="flex flex-wrap items-center justify-between gap-2 border-t border-line py-2 first:border-t-0">
                  <span className="min-w-0 text-body text-fg">{target ? `${target.name} · bail ${target.leaseReference}` : 'Dossier'}</span>
                  <Badge tone={status.tone}>{status.label}</Badge>
                </li>
              );
            })}
          </ul>
          <div className="flex justify-end p-4">
            <Button onClick={close} data-autofocus>Fermer</Button>
          </div>
        </DialogContent>
      ) : (
        <Confirmation targets={targets} pending={send.isPending} failure={send.error ? errorMessage(send.error) : null} onConfirm={() => { confirm(targets); }} />
      )}
    </Dialog>
  );
}

function resultSummary(batch: ReminderBatch): string {
  const { queued, already_reminded: already, no_account: noAccount, nothing_due: nothing } = batch.counts;
  return [
    queued === 0 ? 'Aucune relance confiée à la notification' : `${plural(queued, 'relance confiée', 'relances confiées')} à la notification`,
    already > 0 ? `${String(already)} déjà relancée${already > 1 ? 's' : ''} aujourd’hui` : null,
    noAccount > 0 ? `${String(noAccount)} sans compte` : null,
    nothing > 0 ? `${String(nothing)} sans somme échue` : null,
  ].filter((part) => part !== null).join(', ').concat('.');
}

function Confirmation({ targets, pending, failure, onConfirm }: { targets: readonly ReminderTarget[]; pending: boolean; failure: string | null; onConfirm: () => void }) {
  const reachable = targets.filter((target) => target.hasAccount && !target.remindedToday);
  const recipients = new Set(reachable.map((target) => target.partyId)).size;
  const noAccount = targets.filter((target) => !target.hasAccount).length;
  const already = targets.filter((target) => target.hasAccount && target.remindedToday).length;
  const tooMany = targets.length > MAX_REMINDER_TARGETS;
  const description =
    recipients === 0
      ? 'Aucun destinataire ne peut être relancé dans cette sélection.'
      : `${plural(recipients, 'destinataire recevra', 'destinataires recevront')} une notification « Rappel de loyer », selon ${recipients > 1 ? 'leurs' : 'ses'} préférences de notification.`;

  return (
    <DialogContent title="Envoyer une relance ?" description={description} className="max-w-[480px]">
      <div className="flex flex-col gap-2 px-4 pt-2 text-body text-fg-muted">
        {reachable.length > recipients ? <p>{`${String(reachable.length)} relances au total, une par bail.`}</p> : null}
        {noAccount > 0 ? <p>{`${plural(noAccount, 'dossier sans espace locataire', 'dossiers sans espace locataire')} : aucun message ne partira.`}</p> : null}
        {already > 0 ? <p>{`${plural(already, 'dossier déjà relancé', 'dossiers déjà relancés')} aujourd’hui.`}</p> : null}
        <p>La relance n’est pas une mise en demeure.</p>
        {tooMany ? <Alert tone="warning">{`Sélectionnez au plus ${String(MAX_REMINDER_TARGETS)} dossiers par envoi.`}</Alert> : null}
        {failure ? <Alert tone="danger" title="Envoi non confirmé">{failure}</Alert> : null}
      </div>
      <div className="flex flex-wrap justify-end gap-2 p-4">
        <DialogClose asChild>
          <Button variant="ghost" disabled={pending} data-autofocus>Annuler</Button>
        </DialogClose>
        <Button loading={pending} disabled={recipients === 0 || tooMany} onClick={onConfirm}>
          {failure ? 'Réessayer l’envoi' : `Envoyer à ${plural(recipients, 'destinataire', 'destinataires')}`}
        </Button>
      </div>
    </DialogContent>
  );
}
