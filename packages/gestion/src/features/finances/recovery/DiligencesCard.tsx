'use client';

import { Badge, Button, Card, CardContent, CardHeader, CardTitle, EmptyState, Icon, cx } from '@eguardimmo/ui';
import { toneTile } from '@eguardimmo/shell';
import { NotebookPen, Plus } from 'lucide-react';
import { useState } from 'react';
import { ActDialog } from './ActDialog';
import { actStyle } from './actStyle';
import { useActs, useRecoveryPermissions } from './hooks';
import { actLabel, isActive } from './labels';
import type { RecoveryAct, RecoveryCase } from './model';
import { CursorPager, useCursorPages } from '../rent/CursorPager';
import { ListLoading, LoadError } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';

const detailOf = (act: RecoveryAct): string => {
  const parts = [act.reference, act.recipientName ? `Destinataire : ${act.recipientName}` : null, act.piecesCount !== null ? `${String(act.piecesCount)} pièces` : null, act.expiresAt ? `Lien valable jusqu’au ${formatDateFr(act.expiresAt.slice(0, 10))}` : null, act.note];
  return [formatDateFr(act.performedOn), ...parts.filter((part): part is string => part !== null && part !== '')].join(' · ');
};

export function DiligencesCard({ recoveryCase }: { recoveryCase: RecoveryCase }) {
  const permissions = useRecoveryPermissions();
  const pages = useCursorPages();
  const [adding, setAdding] = useState(false);
  const acts = useActs(recoveryCase.id, { cursor: pages.cursor });
  const rows = acts.data?.items ?? [];
  const editable = permissions.write && isActive(recoveryCase.status);

  return (
    <Card role="region" aria-label="Chronologie du dossier" className="gap-3">
      <CardHeader>
        <CardTitle as="h2">Chronologie du dossier</CardTitle>
        {editable ? (
          <Button variant="secondary" size="sm" onClick={() => { setAdding(true); }}>
            <Icon icon={Plus} />
            Ajouter une diligence
          </Button>
        ) : null}
      </CardHeader>
      <CardContent className="flex flex-col gap-3">
        {acts.isError ? <LoadError title={acts.error?.message ?? 'Le carnet n’a pas pu être chargé'} /> : null}
        {acts.isPending && !acts.isError ? <ListLoading label="Chargement du carnet" /> : null}
        {acts.data && rows.length === 0 ? <EmptyState icon={NotebookPen} title="Aucune diligence" description="Ajoutez une relance, un appel ou une mise en demeure pour tracer les démarches." /> : null}
        {rows.length > 0 ? (
          <ol aria-label="Carnet des diligences" className="flex flex-col">
            {rows.map((act) => {
              const style = actStyle[act.type];
              return (
                <li key={act.id} className="flex min-h-12 items-start gap-2.5 border-t border-line py-2 first:border-t-0">
                  <span className={cx('inline-flex size-7 shrink-0 items-center justify-center rounded-md', toneTile[style.tone])}>
                    <Icon icon={style.icon} />
                  </span>
                  <span className="flex min-w-0 flex-1 flex-col">
                    <b className="text-body-strong text-fg">{actLabel[act.type]}</b>
                    <span className="text-caption text-fg-subtle [overflow-wrap:anywhere]">{detailOf(act)}</span>
                  </span>
                  {act.type === 'transmission' || act.type === 'revocation' ? <Badge tone="info">Automatique</Badge> : null}
                </li>
              );
            })}
          </ol>
        ) : null}
        <CursorPager pages={pages} nextCursor={acts.data?.nextCursor ?? null} label="Pagination du carnet" />
      </CardContent>
      <ActDialog caseId={recoveryCase.id} open={adding} onClose={() => { setAdding(false); }} />
    </Card>
  );
}
