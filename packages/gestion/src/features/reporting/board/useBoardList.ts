'use client';

import { useState } from 'react';
import { z } from 'zod';
import { useReportsBoard } from '../hooks';
import { statusBadge } from '../labels';
import { legalText, matches } from '../../finances/ownerfunds/overview/format';
import { monthsBack } from '../../finances/ownerfunds/overview/months';
import { monthRange } from './period';
import type { BoardRow } from './schemas';

export const BOARD_TABS = ['pending', 'generated', 'sent', 'all'] as const;
export type BoardTab = (typeof BOARD_TABS)[number];

export const BOARD_COLUMNS = [
  { value: 'period', label: 'Période' },
  { value: 'collected', label: 'Loyers encaissés' },
  { value: 'fees', label: 'Honoraires' },
  { value: 'net', label: 'Net à reverser' },
  { value: 'sent', label: 'Dernier envoi' },
  { value: 'status', label: 'État' },
];

export const boardStatusBadge = (status: BoardRow['status']) => (status === 'to_generate' ? { label: 'À générer', tone: 'neutral' as const } : statusBadge[status]);

export const boardFiltersSchema = z.object({
  tab: z.union([z.literal(''), z.enum(BOARD_TABS)]).catch(''),
  month: z.string().regex(/^(\d{4}-(0[1-9]|1[0-2]))?$/).catch(''),
  q: z.string().max(100).catch(''),
  field: z.enum(['all', 'mandant', 'number']).catch('all'),
  mandant: z.union([z.literal(''), z.guid()]).catch(''),
  sending: z.enum(['', 'sent', 'never']).catch(''),
  status: z.enum(['', 'to_generate', 'draft']).catch(''),
});

export type BoardFilters = z.infer<typeof boardFiltersSchema>;

const searched = (row: BoardRow, field: BoardFilters['field']): string[] => {
  const mandant = [row.mandant.display_name, legalText(row.mandant)];
  const numbers = [row.report?.number ?? '', ...row.mandates.map((mandate) => mandate.reference)];
  if (field === 'mandant') return mandant;
  return field === 'number' ? numbers : [...mandant, ...numbers];
};

export function useBoardList(initialTab: BoardTab | '') {
  const [filters, setFilters] = useState<BoardFilters>(() => boardFiltersSchema.parse({ tab: initialTab }));
  const [selected, setSelected] = useState<ReadonlySet<string>>(new Set());
  const [page, setPage] = useState(1);
  const [size, setSize] = useState(25);
  const [visible, setVisible] = useState<string[]>(() => BOARD_COLUMNS.map((column) => column.value));
  const month = filters.month === '' ? monthsBack(1) : filters.month;
  const range = monthRange(month);
  const board = useReportsBoard(range.from, range.to);
  const tab: BoardTab = filters.tab === '' ? (board.isError ? 'all' : 'pending') : filters.tab;
  const inTab = (board.data?.rows ?? []).filter((row) => (tab === 'generated' ? row.status === 'generated' : row.status === 'to_generate' || row.status === 'draft'));
  const shown = inTab.filter(
    (row) =>
      (filters.mandant === '' || row.mandant.id === filters.mandant) &&
      (filters.sending === '' || (filters.sending === 'sent') === (row.last_sent !== null)) &&
      (filters.status === '' || tab === 'generated' || row.status === filters.status) &&
      matches(filters.q, ...searched(row, filters.field)),
  );
  const selectable = shown.filter((row) => row.status === 'to_generate').map((row) => row.mandant.id);
  const selectedIds = selectable.filter((id) => selected.has(id));
  const patch = (changes: Partial<BoardFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    if (changes.month !== undefined || changes.tab !== undefined) setSelected(new Set());
  };
  const apply = (saved: unknown) => {
    setFilters(boardFiltersSchema.parse(saved));
    setSelected(new Set());
    setPage(1);
  };
  return { filters, patch, apply, tab, month, range, board, inTab, shown, selectable, selectedIds, setSelected, page, setPage, size, setSize, visible, setVisible };
}

export type BoardList = ReturnType<typeof useBoardList>;
