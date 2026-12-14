'use client';

import { Badge, Button, Dialog, DialogClose, DialogContent } from '@eguardimmo/ui';
import { useState } from 'react';
import { runWithProof } from '../../activity/runWithProof';
import { countText } from '../../finances/overview/pages';
import { errorMessage } from '../../locataires/kit';
import { OrgApiError } from '../../orgapi/errors';
import { useOrgInfoSource } from '../../orgapi/source';
import { useTwoFactorProof } from '../../reauth';
import { usePublishStatement } from '../hooks';
import { mandantName } from './overviewView';
import type { MandantOverviewRow } from './schemas';

const ABANDONED = 'Envoi annulé : votre identité n’a pas été confirmée.';
const STOPPING = new Set(['rate_limited', 'forbidden', 'two_factor_required', 'unauthenticated']);

type Outcome = { status: 'sent' } | { status: 'failed'; message: string } | { status: 'skipped' };

export function PublishDialog({ rows, onClose }: { rows: readonly MandantOverviewRow[] | null; onClose: () => void }) {
  return (
    <Dialog open={rows !== null} onOpenChange={(next) => { if (!next) onClose(); }}>
      <DialogContent
        title="Envoyer aux mandants"
        description="Chaque mandant verra son relevé dans son espace, avec le PDF. Une publication ne se retire pas : seule une rectification peut la remplacer."
        className="max-w-[560px]"
      >
        {rows === null ? null : <PublishForm rows={rows} />}
      </DialogContent>
    </Dialog>
  );
}

function PublishForm({ rows }: { rows: readonly MandantOverviewRow[] }) {
  const info = useOrgInfoSource();
  const proof = useTwoFactorProof(info.confirmTwoFactor);
  const publish = usePublishStatement();
  const [targets] = useState(rows);
  const [outcomes, setOutcomes] = useState<ReadonlyMap<string, Outcome>>(new Map());
  const [step, setStep] = useState<'confirm' | 'running' | 'done'>('confirm');

  const run = async () => {
    setStep('running');
    let stopped = false;
    for (const row of targets) {
      const { statement, mandant } = row;
      if (statement === null) continue;
      let outcome: Outcome = { status: 'skipped' };
      if (!stopped) {
        try {
          await runWithProof(proof, () => publish.mutateAsync({ id: statement.id, lockVersion: statement.lock_version }), ABANDONED);
          outcome = { status: 'sent' };
        } catch (error) {
          outcome = { status: 'failed', message: errorMessage(error) };
          stopped = (error instanceof Error && error.message === ABANDONED) || (error instanceof OrgApiError && STOPPING.has(error.kind));
        }
      }
      setOutcomes((current) => new Map([...current, [mandant.id, outcome]]));
    }
    setStep('done');
  };

  return (
    <div className="flex max-h-[70vh] flex-col gap-3 overflow-y-auto p-4">
      <ul className="flex flex-col gap-2" aria-label="Relevés à envoyer">
        {targets.map((row) => {
          const outcome = outcomes.get(row.mandant.id);
          return (
            <li key={row.mandant.id} className="flex flex-wrap items-center justify-between gap-2 border-b border-line pb-2 text-body">
              <span className="font-semibold [overflow-wrap:anywhere]">{mandantName(row)}</span>
              {outcome === undefined ? null : (
                <span className="flex flex-col items-end gap-1">
                  <Badge tone={outcome.status === 'sent' ? 'success' : outcome.status === 'failed' ? 'danger' : 'neutral'}>
                    {outcome.status === 'sent' ? 'Envoyé' : outcome.status === 'failed' ? 'Échec' : 'Non envoyé'}
                  </Badge>
                  {outcome.status === 'failed' ? <span className="text-caption text-fg-danger">{outcome.message}</span> : null}
                </span>
              )}
            </li>
          );
        })}
      </ul>
      <div className="flex flex-wrap justify-end gap-2">
        <DialogClose asChild>
          <Button variant="ghost" disabled={step === 'running'}>{step === 'done' ? 'Fermer' : 'Retour'}</Button>
        </DialogClose>
        {step === 'done' ? null : (
          <Button loading={step === 'running'} onClick={() => { void run(); }}>{`Publier ${countText(targets.length, 'relevé', 'relevés')}`}</Button>
        )}
      </div>
      {proof.dialog}
    </div>
  );
}
