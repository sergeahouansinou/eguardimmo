import { BUCKET_SHORT, followUpText } from './agedBalanceView';
import { tenantLabel } from './debtLabels';
import { AGING_BUCKETS } from './model';
import type { AgedBalanceRow } from './model';
import { moneyText } from '../rent/labels';
import { downloadCsv, toCsv } from '../../locataires/kit/csv';
import { formatDateFr } from '../../locataires/kit/dates';

export function downloadBalance(rows: readonly AgedBalanceRow[], asOf: string): string {
  const headers = ['Locataire', 'Bail', 'Lot', 'Immeuble', 'Mandant', 'Dette totale', 'Non échu', ...AGING_BUCKETS.map((bucket) => BUCKET_SHORT[bucket]), 'Dernier paiement', 'Suivi', 'Dossier'];
  const lines = rows.map((row) => [
    tenantLabel(row.name),
    row.leaseReference,
    row.unit?.reference ?? '',
    row.unit?.propertyName ?? '',
    row.mandant?.name ?? '',
    moneyText(row.outstanding),
    moneyText(row.notDue),
    ...AGING_BUCKETS.map((bucket) => moneyText(row.buckets[bucket])),
    formatDateFr(row.lastPaymentOn),
    followUpText(row, asOf),
    row.followUp?.number ?? '',
  ]);
  const filename = `balance-agee-${asOf}.csv`;
  downloadCsv(filename, toCsv(headers, lines));
  return filename;
}
