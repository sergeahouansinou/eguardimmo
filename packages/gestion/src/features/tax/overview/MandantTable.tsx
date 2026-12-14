'use client';

import { Avatar, Badge, EntityCell, SelectAllCell, SelectCell, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { Download, FilePlus2, FileText, Send } from 'lucide-react';
import { dashMoney, initials } from '../../finances/ownerfunds/overview/format';
import { ActionMenu, useGestionNavigation } from '../../locataires/kit';
import type { ActionItem } from '../../locataires/kit';
import { taxPaths } from '../paths';
import { mandantName, mandantStateBadge } from './overviewView';
import type { MandantFilterState, MandantSort } from './overviewView';
import type { MandantOverviewRow } from './schemas';

export interface MandantActions {
  generate: ((row: MandantOverviewRow) => void) | null;
  publish: ((row: MandantOverviewRow) => void) | null;
  download: ((row: MandantOverviewRow, format: 'pdf' | 'csv') => void) | null;
}

export function MandantTable({ rows, year, filters, columns, selection, actions, onSort }: {
  rows: readonly MandantOverviewRow[];
  year: number;
  filters: MandantFilterState;
  columns: readonly string[];
  selection: Selection;
  actions: MandantActions;
  onSort: (sort: MandantSort, direction: 'asc' | 'desc') => void;
}) {
  const { Link, push } = useGestionNavigation();
  const shown = (column: string) => columns.includes(column);
  const sortOf = (sort: MandantSort) => (filters.sort === sort ? filters.direction : null);
  const toggle = (sort: MandantSort) => () => {
    const initial = sort === 'mandant' ? 'asc' : 'desc';
    onSort(sort, filters.sort !== sort ? initial : filters.direction === 'asc' ? 'desc' : 'asc');
  };

  const itemsOf = (row: MandantOverviewRow): ActionItem[] => {
    const items: ActionItem[] = [];
    const { statement } = row;
    if (statement) items.push({ id: 'view', label: 'Voir le relevé', icon: FileText, onSelect: () => { push(taxPaths.summary(statement.id)); } });
    const { generate, publish, download } = actions;
    if (row.state === 'to_generate' && generate) items.push({ id: 'generate', label: 'Générer le relevé', icon: FilePlus2, onSelect: () => { generate(row); } });
    if (row.state === 'ready' && publish) items.push({ id: 'publish', label: 'Envoyer au mandant', icon: Send, onSelect: () => { publish(row); } });
    if (statement && download) {
      items.push({ id: 'pdf', label: 'Télécharger le PDF', icon: Download, onSelect: () => { download(row, 'pdf'); } });
      items.push({ id: 'csv', label: 'Exporter les lignes (CSV)', icon: Download, onSelect: () => { download(row, 'csv'); } });
    }
    return items;
  };

  return (
    <Table density="list" aria-label="Fiscalité des mandants" scrollLabel="Fiscalité des mandants, défilement horizontal">
      <TableHead>
        <TableRow>
          <SelectAllCell state={selection.state} onToggle={selection.toggleAll} />
          <SortHeaderCell sort={sortOf('mandant')} onSort={toggle('mandant')}>Mandant</SortHeaderCell>
          {shown('gross') ? <SortHeaderCell numeric sort={sortOf('gross')} onSort={toggle('gross')}>Revenus bruts</SortHeaderCell> : null}
          {shown('deductible') ? <SortHeaderCell numeric sort={sortOf('deductible')} onSort={toggle('deductible')}>Charges déductibles</SortHeaderCell> : null}
          {shown('net') ? <SortHeaderCell numeric sort={sortOf('net')} onSort={toggle('net')}>Revenu net</SortHeaderCell> : null}
          {shown('regime') ? <TableHeaderCell>Régime</TableHeaderCell> : null}
          {shown('state') ? <TableHeaderCell>État</TableHeaderCell> : null}
          <TableHeaderCell>Actions</TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((row) => {
          const name = mandantName(row);
          const badge = mandantStateBadge[row.state];
          const items = itemsOf(row);
          return (
            <TableRow key={row.mandant.id} selected={selection.isSelected(row.mandant.id)}>
              <SelectCell checked={selection.isSelected(row.mandant.id)} onToggle={() => { selection.toggle(row.mandant.id); }} label={`Sélectionner ${name}`} />
              <TableCell strong>
                <EntityCell
                  media={<Avatar initials={initials(name)} />}
                  title={row.statement ? <Link href={taxPaths.summary(row.statement.id)} className="underline-offset-2 hover:underline">{name}</Link> : name}
                  subtitle={`Exercice ${String(year)}`}
                />
              </TableCell>
              {shown('gross') ? <TableCell numeric>{dashMoney(row.gross)}</TableCell> : null}
              {shown('deductible') ? <TableCell numeric>{dashMoney(row.deductible)}</TableCell> : null}
              {shown('net') ? <TableCell numeric>{dashMoney(row.net)}</TableCell> : null}
              {shown('regime') ? (
                <TableCell>
                  {row.regime === null ? '—' : (
                    <span className="flex flex-col">
                      <span>Réel (2044)</span>
                      {row.micro_eligible ? <span className="text-caption text-fg-subtle">Micro-foncier possible</span> : null}
                    </span>
                  )}
                </TableCell>
              ) : null}
              {shown('state') ? <TableCell><Badge tone={badge.tone}>{badge.label}</Badge></TableCell> : null}
              <TableCell>{items.length > 0 ? <ActionMenu label={`Plus d’actions sur ${name}`} items={items} /> : null}</TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}
