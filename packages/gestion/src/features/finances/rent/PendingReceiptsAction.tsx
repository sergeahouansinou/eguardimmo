'use client';

import { Button, ConfirmDialog, Icon } from '@eguardimmo/ui';
import { Send } from 'lucide-react';
import { useState } from 'react';
import { useIssuePendingReceipts } from './hooks';
import { batchMessage } from './outcomes';
import { errorMessage, useNotify } from '../../locataires/kit';

export function PendingReceiptsAction({ label }: { label: string }) {
  const notify = useNotify();
  const issuePending = useIssuePendingReceipts();
  const [confirming, setConfirming] = useState(false);

  const runBatch = async () => {
    setConfirming(false);
    try {
      notify({ title: 'Quittances en attente traitées', description: batchMessage(await issuePending.mutateAsync(), { none: 'Aucune quittance à émettre.', one: 'quittance émise', many: 'quittances émises' }) });
    } catch (error) {
      notify({ tone: 'danger', title: 'Émission impossible', description: errorMessage(error) });
    }
  };

  return (
    <>
      <Button variant="secondary" loading={issuePending.isPending} onClick={() => { setConfirming(true); }}><Icon icon={Send} />{label}</Button>
      <ConfirmDialog
        open={confirming}
        onOpenChange={setConfirming}
        title="Émettre les quittances en attente ?"
        description="Une quittance est émise pour chaque échéance soldée dont la quittance n’a pas pu l’être automatiquement (100 au plus à la fois). Les échéances soldées par chèque restent à demander une à une."
        confirmLabel="Émettre les quittances"
        loading={issuePending.isPending}
        onConfirm={() => { void runBatch(); }}
      />
    </>
  );
}
