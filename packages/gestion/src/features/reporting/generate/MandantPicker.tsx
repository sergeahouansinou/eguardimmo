'use client';

import { Checkbox } from '@eguardimmo/ui';
import { BATCH_MAX } from '../api/reportingPayloads';
import { plural } from '../labels';
import type { MandantOption } from '../model';
import type { BoardRow } from '../board/schemas';
import { dashMoney, legalText } from '../../finances/ownerfunds/overview/format';

export function MandantPicker({
  options,
  rows,
  chosen,
  full,
  onToggle,
}: {
  options: readonly MandantOption[];
  rows: ReadonlyMap<string, BoardRow>;
  chosen: ReadonlySet<string>;
  full: boolean;
  onToggle: (id: string) => void;
}) {
  return (
    <ul className="grid max-h-80 grid-cols-1 gap-x-4 overflow-auto lg:grid-cols-2">
      {options.map((mandant) => {
        const checked = chosen.has(mandant.partyId);
        const row = rows.get(mandant.partyId);
        return (
          <li key={mandant.partyId} className="flex min-w-0 items-center justify-between gap-3 border-b border-line py-2">
            <span className="flex min-w-0 flex-col">
              <Checkbox label={mandant.name} checked={checked} disabled={!checked && full} onChange={() => { onToggle(mandant.partyId); }} />
              {row ? <span className="pl-6 text-caption text-fg-subtle">{`${legalText(row.mandant)} · ${plural(row.unit_count, 'lot', 'lots')}`}</span> : null}
            </span>
            {row ? <span className="shrink-0 text-body-strong text-fg tabular-nums">{dashMoney(row.net)}</span> : null}
          </li>
        );
      })}
    </ul>
  );
}

export const isFull = (selected: number): boolean => selected >= BATCH_MAX;
