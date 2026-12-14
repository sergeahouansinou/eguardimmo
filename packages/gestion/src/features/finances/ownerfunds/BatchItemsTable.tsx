'use client';

import { Badge, Button, EntityCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { itemBadge, exclusionLabel, moneyText } from './labels';
import type { PayoutBatch, PayoutItem } from './model';
import type { PartyNames } from './hooks';
import { useOwnerFundsPermissions } from './hooks';
import { legalText } from './overview/format';
import type { BatchSummary } from './overview/schemas';
import { sumMoney } from './totals';
import { formatDateFr } from '../../locataires/kit/dates';

export type ItemAction = 'include' | 'exclude' | 'execute' | 'fail' | 'return';

export function availableActions(batch: PayoutBatch, item: PayoutItem, permissions: { prepare: boolean; sensitive: boolean }): ItemAction[] {
  const actions: ItemAction[] = [];
  if (batch.status === 'draft' && permissions.prepare) {
    if (item.status === 'included') actions.push('exclude');
    if (item.status === 'excluded' && item.exclusionReason === 'manual') actions.push('include');
  }
  if (item.status === 'pending' && permissions.sensitive) actions.push('execute', 'fail');
  if (item.status === 'paid' && permissions.sensitive) actions.push('return');
  return actions;
}

const ACTION_LABEL: Record<ItemAction, string> = {
  include: 'Inclure',
  exclude: 'Exclure',
  execute: 'Exécuter',
  fail: 'Signaler un échec',
  return: 'Retour bancaire',
};

export function BatchItemsTable({
  batch,
  items,
  label,
  names,
  summary,
  totalled = false,
  onAction,
}: {
  batch: PayoutBatch;
  items: readonly PayoutItem[];
  label: string;
  names: PartyNames;
  summary?: BatchSummary | undefined;
  totalled?: boolean;
  onAction: (action: ItemAction, item: PayoutItem) => void;
}) {
  const permissions = useOwnerFundsPermissions();
  const details = new Map(summary?.items.map((line) => [line.id, line]));
  const draft = batch.status === 'draft';
  const net = sumMoney(items.map((item) => item.netAmount));
  const fees = sumMoney(items.map((item) => item.feesSettled));
  return (
    <Table density="list" aria-label={label}>
      <TableHead>
        <TableRow>
          <TableHeaderCell>Bénéficiaire</TableHeaderCell>
          <TableHeaderCell>Compte</TableHeaderCell>
          <TableHeaderCell>Libellé</TableHeaderCell>
          <TableHeaderCell numeric>Montant</TableHeaderCell>
          <TableHeaderCell numeric>Honoraires réglés</TableHeaderCell>
          <TableHeaderCell>État</TableHeaderCell>
          <TableHeaderCell>Virement</TableHeaderCell>
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {items.map((item) => {
          const badge = itemBadge[item.status];
          const actions = availableActions(batch, item, permissions);
          const detail = details.get(item.id);
          return (
            <TableRow key={item.id}>
              <TableCell>
                <EntityCell title={names(item.mandantId)} subtitle={detail ? legalText(detail.mandant) : undefined} />
              </TableCell>
              <TableCell>{item.bankLast4 === null ? '—' : `IBAN •••• ${item.bankLast4}`}</TableCell>
              <TableCell>
                <span className="block">{detail?.label ?? (draft ? 'Attribué à la validation' : '—')}</span>
                {detail && detail.mandates.length > 0 ? <span className="block text-caption text-fg-subtle">{detail.mandates.map((mandate) => mandate.reference).join(', ')}</span> : null}
              </TableCell>
              <TableCell numeric strong>{moneyText(item.netAmount)}</TableCell>
              <TableCell numeric>{draft ? '—' : moneyText(item.feesSettled)}</TableCell>
              <TableCell>
                <span className="flex flex-col items-start gap-1">
                  <Badge tone={badge.tone}>{badge.label}</Badge>
                  {item.exclusionReason ? <span className="text-caption text-fg-subtle">{exclusionLabel[item.exclusionReason]}</span> : null}
                  {item.failureReason ? <span className="text-caption text-fg-subtle">{item.failureReason}</span> : null}
                </span>
              </TableCell>
              <TableCell>
                {item.executedOn ? `${formatDateFr(item.executedOn)}${item.bankReference ? ` · ${item.bankReference}` : ''}${item.executedSolo ? ' · sans second approbateur' : ''}` : '—'}
              </TableCell>
              <TableCell>
                <span className="flex gap-1">
                  {actions.map((action) => (
                    <Button key={action} variant="ghost" size="sm" onClick={() => { onAction(action, item); }}>
                      {ACTION_LABEL[action]}{' '}<span className="sr-only">{`pour ${names(item.mandantId)}`}</span>
                    </Button>
                  ))}
                </span>
              </TableCell>
            </TableRow>
          );
        })}
        {totalled && items.length > 0 ? (
          <TableRow total>
            <TableCell strong>Total</TableCell>
            <TableCell />
            <TableCell />
            <TableCell numeric>{net ? moneyText(net) : '—'}</TableCell>
            <TableCell numeric>{fees && !draft ? moneyText(fees) : '—'}</TableCell>
            <TableCell />
            <TableCell />
            <TableCell />
          </TableRow>
        ) : null}
      </TableBody>
    </Table>
  );
}
