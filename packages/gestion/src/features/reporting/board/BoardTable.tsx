'use client';

import { Badge, EntityCell, IconButton, Menu, MenuContent, MenuItem, MenuTrigger, SelectAllCell, SelectCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { Eye, MoreHorizontal, ScrollText, UserRound } from 'lucide-react';
import { periodText } from '../labels';
import { reportingPaths } from '../paths';
import type { Money } from '../model';
import { useGestionNavigation } from '../../locataires/kit';
import { dashMoney, legalText } from '../../finances/ownerfunds/overview/format';
import { sumMoney } from '../../finances/ownerfunds/totals';
import { lastSentText } from './text';
import { boardStatusBadge } from './useBoardList';
import type { BoardList } from './useBoardList';
import type { BoardRow } from './schemas';

export const generateHref = (range: { from: string; to: string }, ids: readonly string[]): string =>
  `${reportingPaths.generate}?${new URLSearchParams({ du: range.from, au: range.to, mandants: ids.join(',') }).toString()}`;

const total = (values: readonly (Money | null)[]): string => {
  const known = values.filter((value): value is Money => value !== null);
  return known.length === values.length ? dashMoney(sumMoney(known)) : '—';
};

export function BoardTable({ list, rows }: { list: BoardList; rows: readonly BoardRow[] }) {
  const { Link } = useGestionNavigation();
  const { visible, range, selectable, selectedIds, shown } = list;
  const has = (column: string) => visible.includes(column);
  const toggle = (id: string) => {
    list.setSelected((current) => {
      const next = new Set(current);
      if (!next.delete(id)) next.add(id);
      return next;
    });
  };

  return (
    <Table density="list" aria-label="Comptes rendus de la période">
      <TableHead>
        <TableRow>
          <SelectAllCell
            label="Sélectionner tous les comptes rendus à générer"
            state={selectedIds.length === 0 ? 'none' : selectedIds.length === selectable.length ? 'all' : 'some'}
            onToggle={() => { list.setSelected(new Set(selectedIds.length === selectable.length ? [] : selectable)); }}
          />
          <TableHeaderCell>Mandant</TableHeaderCell>
          {has('period') ? <TableHeaderCell>Période</TableHeaderCell> : null}
          {has('collected') ? <TableHeaderCell numeric>Loyers encaissés</TableHeaderCell> : null}
          {has('fees') ? <TableHeaderCell numeric>Honoraires</TableHeaderCell> : null}
          {has('net') ? <TableHeaderCell numeric>Net à reverser</TableHeaderCell> : null}
          {has('sent') ? <TableHeaderCell>Dernier envoi</TableHeaderCell> : null}
          {has('status') ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const { id, display_name: name } = row.mandant;
          const badge = boardStatusBadge(row.status);
          return (
            <TableRow key={id} selected={selectedIds.includes(id)}>
              {row.status === 'to_generate' ? (
                <SelectCell label={`Sélectionner ${name}`} checked={selectedIds.includes(id)} onToggle={() => { toggle(id); }} />
              ) : (
                <TableCell />
              )}
              <TableCell>
                <EntityCell
                  title={row.report ? <Link href={reportingPaths.report(row.report.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{name}</Link> : name}
                  subtitle={legalText(row.mandant)}
                />
              </TableCell>
              {has('period') ? <TableCell>{periodText({ start: range.from, end: range.to })}</TableCell> : null}
              {has('collected') ? <TableCell numeric>{dashMoney(row.collected)}</TableCell> : null}
              {has('fees') ? <TableCell numeric>{dashMoney(row.fees)}</TableCell> : null}
              {has('net') ? <TableCell numeric strong>{dashMoney(row.net)}</TableCell> : null}
              {has('sent') ? <TableCell>{lastSentText(row)}</TableCell> : null}
              {has('status') ? <TableCell><Badge tone={badge.tone}>{badge.label}</Badge></TableCell> : null}
              <TableCell>
                <Menu>
                  <MenuTrigger asChild>
                    <IconButton label={`Plus d’actions pour ${name}`} icon={MoreHorizontal} />
                  </MenuTrigger>
                  <MenuContent>
                    {row.report ? (
                      <MenuItem icon={Eye} href={reportingPaths.report(row.report.id)}>{row.status === 'draft' ? 'Reprendre le brouillon' : 'Ouvrir le compte rendu'}</MenuItem>
                    ) : (
                      <MenuItem icon={ScrollText} href={generateHref(range, [id])}>Générer</MenuItem>
                    )}
                    <MenuItem icon={ScrollText} href={reportingPaths.statement(id)}>Voir le relevé</MenuItem>
                    <MenuItem icon={UserRound} href={reportingPaths.mandant(id)}>Voir le mandant</MenuItem>
                  </MenuContent>
                </Menu>
              </TableCell>
            </TableRow>
          );
        })}
        <TableRow total>
          <TableCell />
          <TableCell strong>Total</TableCell>
          {has('period') ? <TableCell /> : null}
          {has('collected') ? <TableCell numeric>{total(shown.map((row) => row.collected))}</TableCell> : null}
          {has('fees') ? <TableCell numeric>{total(shown.map((row) => row.fees))}</TableCell> : null}
          {has('net') ? <TableCell numeric>{total(shown.map((row) => row.net))}</TableCell> : null}
          {has('sent') ? <TableCell /> : null}
          {has('status') ? <TableCell /> : null}
          <TableCell />
        </TableRow>
      </TableBody>
    </Table>
  );
}
