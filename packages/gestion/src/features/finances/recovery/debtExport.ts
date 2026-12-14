import { nextStepLabel, tenantLabel } from './debtLabels';
import type { DebtQuery, DebtRow } from './debtModel';
import type { RecoverySource } from './source';
import { moneyText } from '../rent/labels';
import { downloadCsv, toCsv } from '../../locataires/kit/csv';
import { formatDateFr } from '../../locataires/kit/dates';

const EXPORT_PAGE_SIZE = 100;
const MAX_EXPORT_PAGES = 30;

export async function loadAllDebts(source: RecoverySource, query: DebtQuery): Promise<{ rows: DebtRow[]; asOf: string }> {
  const rows: DebtRow[] = [];
  for (let page = 1; page <= MAX_EXPORT_PAGES; page += 1) {
    const result = await source.debts({ ...query, page, perPage: EXPORT_PAGE_SIZE });
    rows.push(...result.rows);
    if (rows.length >= result.total || result.rows.length === 0) return { rows, asOf: result.asOf };
  }
  throw new Error(`Plus de ${String(MAX_EXPORT_PAGES * EXPORT_PAGE_SIZE)} dettes : affinez les filtres avant d’exporter.`);
}

export function downloadDebts(rows: readonly DebtRow[], asOf: string): void {
  const headers = ['Locataire', 'Bail', 'Logement', 'Immeuble', 'Mandant', 'Échéance', 'Reste dû', 'Retard (jours)', 'Dernière relance', 'Prochaine étape', 'Dossier'];
  const lines = rows.map((row) => [
    tenantLabel(row.partyName),
    row.leaseReference,
    row.unit?.reference ?? '',
    row.unit?.propertyName ?? '',
    row.mandant?.name ?? '',
    formatDateFr(row.oldestDueDate),
    moneyText(row.outstanding),
    row.daysOverdue === null ? '' : String(row.daysOverdue),
    formatDateFr(row.reminders.lastOn),
    row.nextStep === null ? '' : nextStepLabel[row.nextStep],
    row.case?.number ?? '',
  ]);
  downloadCsv(`impayes-${asOf}.csv`, toCsv(headers, lines));
}
