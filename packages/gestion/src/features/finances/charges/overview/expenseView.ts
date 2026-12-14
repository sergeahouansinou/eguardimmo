import type { BadgeTone } from '@eguardimmo/ui';
import { downloadCsv, toCsv } from '../../../locataires/kit/csv';
import { formatDateFr } from '../../../locataires/kit/dates';
import { moneyText } from '../labels';
import type { ExpenseOverviewRow } from './schemas';

export const expenseStateBadge: Record<ExpenseOverviewRow['state'], { label: string; tone: BadgeTone }> = {
  to_approve: { label: 'À valider', tone: 'warning' },
  to_pay: { label: 'À payer', tone: 'neutral' },
  paid: { label: 'Payée', tone: 'success' },
  recorded: { label: 'Sans règlement', tone: 'neutral' },
};

export const recoverableText: Record<'none' | 'partial' | 'full', string> = { none: 'Non', partial: 'Partiel', full: 'Oui' };

export const expenseKey = (row: ExpenseOverviewRow): string => `${row.source}-${row.id}`;
export const supplierName = (row: ExpenseOverviewRow): string => row.supplier.name ?? row.reference ?? 'Fournisseur non renseigné';
export const placeName = (row: ExpenseOverviewRow): string => row.unit?.reference ?? row.property?.name ?? '—';
export const placeDetail = (row: ExpenseOverviewRow): string => row.mandant?.name ?? (row.unit ? (row.property?.name ?? '') : '');

export function downloadExpenseRows(rows: readonly ExpenseOverviewRow[], asOf: string): void {
  const headers = ['Date', 'Fournisseur', 'Lot', 'Immeuble', 'Mandant', 'Catégorie', 'Montant TTC', 'Refacturable', 'État', 'Référence'];
  const lines = rows.map((row) => [
    formatDateFr(row.date),
    supplierName(row),
    row.unit?.reference ?? '',
    row.property?.name ?? '',
    row.mandant?.name ?? '',
    row.category.label,
    moneyText(row.amount),
    row.recoverable ? moneyText(row.recoverable.amount) : '',
    expenseStateBadge[row.state].label,
    row.reference ?? '',
  ]);
  downloadCsv(`depenses-selection-${asOf}.csv`, toCsv(headers, lines));
}
