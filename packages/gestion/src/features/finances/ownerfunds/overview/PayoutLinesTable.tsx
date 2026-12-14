'use client';

import { Badge, EntityCell, IconButton, Menu, MenuContent, MenuItem, MenuTrigger, SelectAllCell, SelectCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { SelectionState } from '@eguardimmo/ui';
import { Eye, Landmark, MoreHorizontal, ShieldAlert } from 'lucide-react';
import { ownerFundsPaths } from '../paths';
import { sumMoney } from '../totals';
import type { Money } from '../model';
import { amountText, bankText } from './payoutLines';
import type { PayoutLine } from './payoutLines';
import { useGestionNavigation } from '../../../locataires/kit';
import { formatDateFr } from '../../../locataires/kit/dates';

export const PAYOUT_COLUMNS = [
  { value: 'mandant', label: 'Mandant', locked: true },
  { value: 'units', label: 'Lots' },
  { value: 'collected', label: 'Encaissé' },
  { value: 'fees', label: 'Honoraires' },
  { value: 'net', label: 'À reverser' },
  { value: 'bank', label: 'Compte' },
  { value: 'date', label: 'Date prévue' },
  { value: 'state', label: 'État' },
  { value: 'payable', label: 'Dû au mandant' },
  { value: 'feesDue', label: 'Honoraires dus' },
  { value: 'estimated', label: 'Honoraires estimés' },
  { value: 'hold', label: 'Retenue' },
];

export const DEFAULT_PAYOUT_COLUMNS = ['mandant', 'units', 'collected', 'fees', 'net', 'bank', 'date', 'state'];

const holdText = (line: PayoutLine): string => {
  if (!line.account) return '—';
  if (line.account.fullHold) return 'Blocage total';
  return line.account.reserve.amount > 0 ? `Réserve ${amountText(line.account.reserve)}` : '—';
};

const total = (values: readonly (Money | null)[]): string => {
  const known = values.filter((value): value is Money => value !== null);
  if (known.length !== values.length) return '—';
  return amountText(sumMoney(known));
};

interface Column {
  value: string;
  label: string;
  numeric?: boolean;
  cell: (line: PayoutLine) => string;
  total?: (lines: readonly PayoutLine[]) => string;
}

const VALUE_COLUMNS: readonly Column[] = [
  { value: 'units', label: 'Lots', numeric: true, cell: (line) => (line.units === null ? '—' : String(line.units)), total: (lines) => String(lines.reduce((sum, line) => sum + (line.units ?? 0), 0)) },
  { value: 'collected', label: 'Encaissé', numeric: true, cell: (line) => amountText(line.collected), total: (lines) => total(lines.map((line) => line.collected)) },
  { value: 'fees', label: 'Honoraires', numeric: true, cell: (line) => amountText(line.fees), total: (lines) => total(lines.map((line) => line.fees)) },
  { value: 'net', label: 'À reverser', numeric: true, cell: (line) => amountText(line.net), total: (lines) => total(lines.map((line) => line.net)) },
  { value: 'bank', label: 'Compte', cell: (line) => bankText(line.bankLast4) },
  { value: 'date', label: 'Date prévue', cell: (line) => formatDateFr(line.scheduledOn) },
];

const EXTRA_COLUMNS: readonly Column[] = [
  { value: 'payable', label: 'Dû au mandant', numeric: true, cell: (line) => amountText(line.account?.payable ?? null) },
  { value: 'feesDue', label: 'Honoraires dus', numeric: true, cell: (line) => amountText(line.account?.feesDue ?? null) },
  { value: 'estimated', label: 'Honoraires estimés', numeric: true, cell: (line) => amountText(line.account?.feesEstimated ?? null) },
  { value: 'hold', label: 'Retenue', cell: holdText },
];

export function PayoutLinesTable({
  label,
  lines,
  totalLines,
  visible,
  selection,
  onHold,
}: {
  label: string;
  lines: readonly PayoutLine[];
  totalLines: readonly PayoutLine[];
  visible: readonly string[];
  selection?: { state: SelectionState; isSelected: (id: string) => boolean; toggle: (id: string) => void; toggleAll: () => void } | undefined;
  onHold?: ((line: PayoutLine) => void) | undefined;
}) {
  const { Link } = useGestionNavigation();
  const shown = (column: Column) => visible.includes(column.value);
  const values = VALUE_COLUMNS.filter(shown);
  const extras = EXTRA_COLUMNS.filter(shown);
  const stateShown = visible.includes('state');

  return (
    <Table density="list" aria-label={label}>
      <TableHead>
        <TableRow>
          {selection ? <SelectAllCell state={selection.state} onToggle={selection.toggleAll} label="Tout sélectionner" /> : null}
          <TableHeaderCell>Mandant</TableHeaderCell>
          {values.map((column) => (
            <TableHeaderCell key={column.value} numeric={column.numeric ?? false}>{column.label}</TableHeaderCell>
          ))}
          {stateShown ? <TableHeaderCell>État</TableHeaderCell> : null}
          {extras.map((column) => (
            <TableHeaderCell key={column.value} numeric={column.numeric ?? false}>{column.label}</TableHeaderCell>
          ))}
          <TableHeaderCell><span className="sr-only">Actions</span></TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {lines.map((line) => (
          <TableRow key={line.id} selected={selection?.isSelected(line.id) ?? false}>
            {selection ? <SelectCell checked={selection.isSelected(line.id)} onToggle={() => { selection.toggle(line.id); }} label={`Inclure ${line.name} dans le lot`} /> : null}
            <TableCell>
              <EntityCell
                title={<Link href={ownerFundsPaths.mandant(line.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{line.name}</Link>}
                subtitle={line.legal}
              />
            </TableCell>
            {values.map((column) => (
              <TableCell key={column.value} numeric={column.numeric ?? false}>{column.cell(line)}</TableCell>
            ))}
            {stateShown ? (
              <TableCell>
                {line.batchId ? (
                  <Link href={ownerFundsPaths.batch(line.batchId)}><Badge tone={line.tone}>{line.stateLabel}</Badge></Link>
                ) : (
                  <Badge tone={line.tone}>{line.stateLabel}</Badge>
                )}
              </TableCell>
            ) : null}
            {extras.map((column) => (
              <TableCell key={column.value} numeric={column.numeric ?? false}>{column.cell(line)}</TableCell>
            ))}
            <TableCell>
              <Menu>
                <MenuTrigger asChild>
                  <IconButton label={`Plus d’actions pour ${line.name}`} icon={MoreHorizontal} />
                </MenuTrigger>
                <MenuContent>
                  <MenuItem icon={Eye} href={ownerFundsPaths.mandant(line.id)}>Voir la fiche</MenuItem>
                  <MenuItem icon={Landmark} href={ownerFundsPaths.requestsOf(line.id)}>Changements d’IBAN</MenuItem>
                  {onHold && line.account ? <MenuItem icon={ShieldAlert} onSelect={() => { onHold(line); }}>Poser une retenue</MenuItem> : null}
                </MenuContent>
              </Menu>
            </TableCell>
          </TableRow>
        ))}
        {lines.length > 0 ? (
          <TableRow total>
            {selection ? <TableCell /> : null}
            <TableCell strong>Total</TableCell>
            {values.map((column) => (
              <TableCell key={column.value} numeric={column.numeric ?? false}>{column.total ? column.total(totalLines) : ''}</TableCell>
            ))}
            {stateShown ? <TableCell /> : null}
            {extras.map((column) => (
              <TableCell key={column.value} />
            ))}
            <TableCell />
          </TableRow>
        ) : null}
      </TableBody>
    </Table>
  );
}
