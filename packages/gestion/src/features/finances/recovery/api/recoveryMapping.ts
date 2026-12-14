import { isCurrency } from '../../../../format/money';
import type { Currency } from '../../../../format/money';
import type { AgedBalance, Bundle, CaseItem, CaseSummary, DebtorsSummary, Money, RecoveryAct, RecoveryCase, Transmission, UnpaidItem } from '../model';
import { toAddress } from './debtMapping';
import { unexpectedResponse, unsupported } from './recoveryErrors';
import type { ApiAct, ApiAgedBalance, ApiBundle, ApiCase, ApiCaseSummary, ApiDebtors, ApiTransmission, ApiUnpaid } from './recoverySchemas';

export function toCurrency(code: string): Currency {
  if (!isCurrency(code)) throw unsupported(`La devise ${code} n’est pas prise en charge par ces écrans.`);
  return code;
}

export function toMoney(api: { amount: number; currency: string }): Money {
  return { amount: api.amount, currency: toCurrency(api.currency) };
}

interface ReceivableFields {
  type: 'installment' | 'invoice';
  installment_id: string | null;
  invoice_id: string | null;
  reference: string | null;
  period: { start: string; end: string } | null;
  issued_on: string | null;
}

function checkReceivable(api: ReceivableFields): void {
  if (api.type === 'installment' && (api.installment_id === null || api.period === null)) throw unexpectedResponse('installment');
  if (api.type === 'invoice' && (api.invoice_id === null || api.reference === null || api.issued_on === null)) throw unexpectedResponse('invoice');
}

export function toDebtors(api: ApiDebtors): DebtorsSummary {
  return {
    asOf: api.meta.as_of,
    total: toMoney(api.meta.total),
    items: api.meta.items,
    buckets: api.meta.buckets.map((bucket) => ({ bucket: bucket.bucket, outstanding: toMoney(bucket.outstanding), items: bucket.items })),
    debtors: api.data.map((debtor) => ({
      partyId: debtor.party.id,
      name: debtor.party.name,
      outstanding: toMoney(debtor.outstanding),
      items: debtor.items,
      oldestDueDate: debtor.oldest_due_date,
      daysOverdue: debtor.days_overdue,
    })),
    unassigned: { items: api.meta.unassigned.items, outstanding: toMoney(api.meta.unassigned.outstanding) },
  };
}

export function toAgedBalance(api: ApiAgedBalance): AgedBalance {
  return {
    asOf: api.meta.as_of,
    total: toMoney(api.meta.total),
    items: api.meta.items,
    buckets: api.meta.buckets.map((bucket) => ({ bucket: bucket.bucket, outstanding: toMoney(bucket.outstanding), items: bucket.items })),
    rows: api.data.map((row) => ({
      partyId: row.party.id,
      name: row.party.name,
      leaseId: row.lease.id,
      leaseReference: row.lease.reference,
      unit: row.unit === null ? null : { id: row.unit.id, reference: row.unit.reference, address: toAddress(row.unit.address), propertyId: row.unit.property.id, propertyName: row.unit.property.name },
      mandant: row.mandant === null ? null : { partyId: row.mandant.party_id, name: row.mandant.name },
      outstanding: toMoney(row.outstanding),
      buckets: {
        '0_30': toMoney(row.buckets['0_30']),
        '31_60': toMoney(row.buckets['31_60']),
        '61_90': toMoney(row.buckets['61_90']),
        over_90: toMoney(row.buckets.over_90),
      },
      items: row.items,
      oldestDueDate: row.oldest_due_date,
      daysOverdue: row.days_overdue,
      lastPaymentOn: row.last_payment_on,
      notDue: toMoney(row.not_due),
      hasAccount: row.has_account,
      reminders: { count: row.reminders.count, lastOn: row.reminders.last_on },
      nextStep: row.next_step,
      followUp: row.case === null ? null : { caseId: row.case.id, number: row.case.number, status: row.case.status, lastAct: row.case.last_act === null ? null : { type: row.case.last_act.type, performedOn: row.case.last_act.performed_on } },
    })),
    unassigned: { items: api.meta.unassigned.items, outstanding: toMoney(api.meta.unassigned.outstanding) },
    notDue: toMoney(api.meta.not_due),
  };
}

export function toUnpaid(api: ApiUnpaid): UnpaidItem {
  checkReceivable(api);
  return {
    type: api.type,
    itemId: api.item_id,
    reference: api.reference,
    leaseId: api.lease.id,
    leaseReference: api.lease.reference,
    partyId: api.party?.id ?? null,
    partyName: api.party?.name ?? null,
    periodStart: api.period?.start ?? null,
    periodEnd: api.period?.end ?? null,
    issuedOn: api.issued_on,
    dueDate: api.due_date,
    daysOverdue: api.days_overdue,
    status: api.status,
    total: toMoney(api.total),
    outstanding: toMoney(api.outstanding),
    caseRef: api.case,
  };
}

export function toCaseSummary(api: ApiCaseSummary): CaseSummary {
  return {
    id: api.id,
    number: api.number,
    status: api.status,
    leaseId: api.lease.id,
    leaseReference: api.lease.reference,
    debtorId: api.debtor.id,
    debtorName: api.debtor.name,
    currency: toCurrency(api.currency),
    openedOn: api.opened_on,
    closedOn: api.closed_on,
    statusReason: api.status_reason,
    itemsCount: api.items_count,
    outstanding: toMoney(api.outstanding),
  };
}

const toItem = (item: ApiCase['items'][number]): CaseItem => {
  checkReceivable(item);
  return {
    id: item.id,
    type: item.type,
    itemId: item.item_id,
    reference: item.reference,
    periodStart: item.period?.start ?? null,
    periodEnd: item.period?.end ?? null,
    issuedOn: item.issued_on,
    dueDate: item.due_date,
    total: toMoney(item.total),
    amountDueAtInclusion: toMoney(item.amount_due_at_inclusion),
    outstanding: item.outstanding === null ? null : toMoney(item.outstanding),
    includedAt: item.included_at,
    removedAt: item.removed_at,
  };
};

export function toCase(api: ApiCase): RecoveryCase {
  return {
    ...toCaseSummary(api),
    items: api.items.map(toItem),
    bundles: (api.bundles ?? []).map((bundle) => ({
      id: bundle.id,
      number: bundle.number,
      generatedOn: bundle.generated_on,
      totalDue: toMoney(bundle.total_due),
      piecesCount: bundle.pieces_count,
      transmissionsCount: bundle.transmissions_count,
    })),
  };
}

export function toAct(api: ApiAct): RecoveryAct {
  return {
    id: api.id,
    caseId: api.case_id,
    type: api.type,
    performedOn: api.performed_on,
    authorUserId: api.author_user_id,
    reference: api.reference,
    note: api.note,
    recipientName: api.details?.recipient_name ?? null,
    piecesCount: api.details?.pieces_count ?? null,
    expiresAt: api.details?.expires_at ?? null,
    createdAt: api.created_at,
  };
}

export function toTransmission(api: ApiTransmission): Transmission {
  return {
    id: api.id,
    bundleId: api.bundle_id,
    recipientPartyId: api.recipient.party_id,
    recipientEmail: api.recipient.email,
    state: api.state,
    expiresAt: api.expires_at,
    revokedAt: api.revoked_at,
    sentAt: api.sent_at,
    firstDownloadedAt: api.first_downloaded_at,
    downloadCount: api.download_count,
    replacesId: api.replaces_id,
    createdAt: api.created_at,
  };
}

export function toBundle(api: ApiBundle): Bundle {
  const currency = toCurrency(api.statement.currency);
  return {
    id: api.id,
    caseId: api.case_id,
    number: api.number,
    generatedOn: api.generated_on,
    sizeBytes: api.size_bytes,
    sha256: api.sha256,
    totalDue: toMoney(api.total_due),
    calledTotal: { amount: api.statement.totals.called, currency },
    pieces: api.pieces.map((piece) => ({ kind: piece.kind, label: piece.label, number: piece.number, fileName: piece.file_name, sha256: piece.sha256 })),
    transmissions: (api.transmissions ?? []).map(toTransmission),
  };
}
