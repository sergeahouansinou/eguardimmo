'use client';

import { Avatar, Badge, Checkbox, EntityCell } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { ActionMenu } from '../kit/ActionMenu';
import type { ActionItem } from '../kit/ActionMenu';
import { useGestionNavigation } from '../kit/navigation';
import { locatairesPaths } from '../paths';
import type { TenantRow } from './api/schemas';
import { exactMoney, initialsFrom, sinceLabel, situationOf, unitAddress, unitTitle } from './format';
import { DebtAmount } from './TenantsTable';

export interface TenantCardsProps {
  rows: readonly TenantRow[];
  selection: Selection;
  largestDebt: number;
  actionsFor: (row: TenantRow) => ActionItem[];
}

export function TenantCards({ rows, selection, largestDebt, actionsFor }: TenantCardsProps) {
  const { Link } = useGestionNavigation();
  return (
    <ul aria-label="Locataires en cartes" className="grid grid-cols-[repeat(auto-fill,minmax(min(100%,18rem),1fr))] gap-3 p-3">
      {rows.map((row) => {
        const pill = situationOf(row);
        return (
          <li key={row.id} className="flex min-w-0 flex-col gap-2 rounded-[10px] border border-line bg-surface p-3">
            <span className="flex items-start justify-between gap-2">
              <span className="flex min-w-0 items-center gap-2">
                <Checkbox label={`Sélectionner ${row.display_name}`} hideLabel checked={selection.isSelected(row.id)} onChange={() => { selection.toggle(row.id); }} />
                <EntityCell
                  media={<Avatar initials={initialsFrom(row.display_name)} size="md" />}
                  title={
                    <Link href={locatairesPaths.detail(row.id)} className="hover:underline">
                      {row.display_name}
                    </Link>
                  }
                  subtitle={sinceLabel(row.since)}
                />
              </span>
              <ActionMenu label={`Plus d’actions, ${row.display_name}`} items={actionsFor(row)} />
            </span>
            <span className="flex min-w-0 flex-col text-caption text-fg-subtle">
              <span className="truncate text-body text-fg">{unitTitle(row)}</span>
              <span className="truncate">{unitAddress(row) ?? '—'}</span>
            </span>
            <span className="flex items-end justify-between gap-2 border-t border-line pt-2">
              <Badge tone={pill.tone}>{pill.label}</Badge>
              {row.debt ? <DebtAmount row={row} largest={largestDebt} /> : <span className="tabular-nums">{row.rent ? exactMoney(row.rent.total) : '—'}</span>}
            </span>
          </li>
        );
      })}
    </ul>
  );
}
