'use client';

import { Button, Checkbox, Icon } from '@eguardimmo/ui';
import { FolderPlus } from 'lucide-react';
import { receivableName } from './debtLabels';
import type { DebtReceivable } from './debtModel';
import type { Money } from './model';
import { moneyText } from '../rent/labels';
import { formatDateFr } from '../../locataires/kit/dates';

export function CaseReceivables({
  receivables,
  excluded,
  total,
  onToggle,
  onOpen,
}: {
  receivables: readonly DebtReceivable[];
  excluded: ReadonlySet<string>;
  total: Money | null;
  onToggle: (itemId: string, checked: boolean) => void;
  onOpen: () => void;
}) {
  const count = receivables.filter((item) => !excluded.has(item.itemId)).length;
  return (
    <section aria-labelledby="case-receivables" className="flex min-w-0 flex-col gap-2 rounded-lg border border-line bg-surface px-4 py-3">
      <h2 id="case-receivables" className="text-block-title text-fg">Créances à mettre en recouvrement</h2>
      <ul>
        {receivables.map((item) => (
          <li key={item.itemId} className="flex min-h-9 flex-wrap items-center justify-between gap-2 border-t border-line py-1.5 first:border-t-0">
            <Checkbox
              label={`${receivableName(item)}, échéance du ${formatDateFr(item.dueDate)}`}
              checked={!excluded.has(item.itemId)}
              onChange={(event) => { onToggle(item.itemId, event.target.checked); }}
            />
            <span className="whitespace-nowrap text-body text-fg">{moneyText(item.outstanding)}</span>
          </li>
        ))}
      </ul>
      <div className="flex flex-wrap items-center justify-between gap-2 border-t border-line pt-2">
        <span className="text-body text-fg-muted">{total ? `Total sélectionné : ${moneyText(total)}` : 'Aucune créance sélectionnée'}</span>
        <Button variant="secondary" size="sm" disabled={count === 0} onClick={onOpen}>
          <Icon icon={FolderPlus} />
          {`Ouvrir un dossier (${String(count)})`}
        </Button>
      </div>
    </section>
  );
}
