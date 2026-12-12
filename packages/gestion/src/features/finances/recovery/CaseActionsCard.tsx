'use client';

import { Button, Card, CardContent, CardHeader, CardTitle, Icon } from '@eguardimmo/ui';
import { CalendarClock, FileText } from 'lucide-react';
import { useState } from 'react';
import { ActDialog } from './ActDialog';
import { useRecoveryPermissions } from './hooks';
import { isActive } from './labels';
import type { ManualActType, RecoveryCase } from './model';

const ACTIONS: readonly { type: ManualActType; title: string; caption: string; label: string; target: string; icon: typeof FileText }[] = [
  { type: 'formal_notice', title: 'Mise en demeure', caption: 'Courrier recommandé avec accusé', label: 'Préparer', target: 'la mise en demeure', icon: FileText },
  { type: 'payment_plan', title: 'Plan de paiement', caption: 'Étaler le reste dû sur plusieurs mois', label: 'Proposer', target: 'un plan de paiement', icon: CalendarClock },
];

export function CaseActionsCard({ recoveryCase }: { recoveryCase: RecoveryCase }) {
  const permissions = useRecoveryPermissions();
  const [type, setType] = useState<ManualActType | null>(null);
  if (!permissions.write || !isActive(recoveryCase.status)) return null;
  return (
    <Card role="region" aria-label="Actions possibles" className="gap-3">
      <CardHeader>
        <CardTitle as="h2">Actions possibles</CardTitle>
      </CardHeader>
      <CardContent className="grid grid-cols-1 gap-3 md:grid-cols-2">
        {ACTIONS.map((action) => (
          <div key={action.type} className="flex min-w-0 items-center gap-2.5 rounded-md border border-line p-2.5">
            <span className="inline-flex size-7 shrink-0 items-center justify-center rounded-md bg-muted text-fg-muted">
              <Icon icon={action.icon} />
            </span>
            <span className="flex min-w-0 flex-1 flex-col">
              <b className="text-body-strong text-fg">{action.title}</b>
              <span className="text-caption text-fg-subtle">{action.caption}</span>
            </span>
            <Button variant="secondary" size="sm" onClick={() => { setType(action.type); }}>
              {`${action.label} `}
              <span className="sr-only">{action.target}</span>
            </Button>
          </div>
        ))}
      </CardContent>
      <ActDialog caseId={recoveryCase.id} open={type !== null} initialType={type ?? 'reminder'} onClose={() => { setType(null); }} />
    </Card>
  );
}
