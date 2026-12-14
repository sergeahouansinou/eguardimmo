import type { Address, DebtorAccount, DebtorLease, DebtPage, DebtRow, LastPayment, NextInstallment, ReminderBatch } from '../debtModel';
import type { ApiAddress, ApiDebtorAccount, ApiDebtRow, ApiDebts, ApiReminders } from './debtSchemas';
import { toMoney } from './recoveryMapping';

interface ApiMoney {
  amount: number;
  currency: string;
}

const optionalMoney = (money: ApiMoney | null) => (money === null ? null : toMoney(money));

export const toAddress = (api: ApiAddress): Address => ({ line1: api.line1, line2: api.line2 ?? null, postalCode: api.postal_code, city: api.city, country: api.country });

export function toDebtRow(api: ApiDebtRow): DebtRow {
  return {
    partyId: api.party.id,
    partyName: api.party.name,
    leaseId: api.lease.id,
    leaseReference: api.lease.reference,
    unit: api.unit === null ? null : { id: api.unit.id, reference: api.unit.reference, address: toAddress(api.unit.address), propertyId: api.unit.property.id, propertyName: api.unit.property.name },
    mandant: api.mandant === null ? null : { partyId: api.mandant.party_id, name: api.mandant.name },
    outstanding: toMoney(api.outstanding),
    items: api.items,
    oldestDueDate: api.oldest_due_date,
    daysOverdue: api.days_overdue,
    hasAccount: api.has_account,
    reminders: { count: api.reminders.count, lastOn: api.reminders.last_on },
    nextStep: api.next_step,
    case: api.case === null ? null : { id: api.case.id, number: api.case.number, status: api.case.status, closedOn: api.case.closed_on, procedure: api.case.procedure },
  };
}

export function toDebtPage({ data, meta }: ApiDebts): DebtPage {
  const { summary } = meta;
  return {
    rows: data.map(toDebtRow),
    asOf: meta.as_of,
    page: meta.page,
    perPage: meta.per_page,
    total: meta.total,
    totalOutstanding: toMoney(meta.total_outstanding),
    tabs: meta.tabs,
    summary: {
      total: toMoney(summary.total),
      debts: summary.debts,
      tenants: summary.tenants,
      mandants: summary.mandants,
      buckets: summary.buckets.map((part) => ({ ...part, outstanding: toMoney(part.outstanding) })),
      distribution: summary.distribution.map((part) => ({ ...part, outstanding: toMoney(part.outstanding) })),
      unassigned: { items: summary.unassigned.items, outstanding: toMoney(summary.unassigned.outstanding) },
    },
    choices: {
      mandants: meta.choices.mandants.map((mandant) => ({ partyId: mandant.party_id, name: mandant.name })),
      properties: meta.choices.properties,
    },
  };
}

const toLastPayment = (api: ApiDebtorAccount['last_payment']): LastPayment | null =>
  api === null ? null : { amount: optionalMoney(api.amount), receivedOn: api.received_on, method: api.method };

const toNextInstallment = (api: ApiDebtorAccount['next_installment']): NextInstallment | null =>
  api === null ? null : { dueDate: api.due_date, amount: optionalMoney(api.amount) };

function toDebtorLease(api: ApiDebtorAccount['leases'][number]): DebtorLease {
  return {
    ...toDebtRow(api),
    receivables: api.receivables.map((item) => ({
      type: item.type,
      itemId: item.item_id,
      reference: item.reference,
      period: item.period,
      issuedOn: item.issued_on,
      dueDate: item.due_date,
      daysOverdue: item.days_overdue,
      total: toMoney(item.total),
      outstanding: toMoney(item.outstanding),
      rent: optionalMoney(item.rent),
      charges: optionalMoney(item.charges),
    })),
    rent: api.rent === null ? null : { rent: toMoney(api.rent.rent), charges: toMoney(api.rent.charges) },
    lastPayment: toLastPayment(api.last_payment),
    nextInstallment: toNextInstallment(api.next_installment),
    onTime: { onTime: api.on_time.on_time, total: api.on_time.total },
    depositHeld: toMoney(api.deposit_held),
    guarantors: api.guarantors === null ? null : api.guarantors.map((guarantor) => ({ partyId: guarantor.party_id, name: guarantor.name, endsOn: guarantor.ends_on })),
    insuredUntil: api.insured_until,
    timeline: api.timeline.map((entry) => ({ ...entry, amount: optionalMoney(entry.amount) })),
  };
}

export function toDebtorAccount(api: ApiDebtorAccount): DebtorAccount {
  return {
    partyId: api.party.id,
    partyName: api.party.name,
    hasAccount: api.has_account,
    tenantSince: api.tenant_since,
    balanceDue: toMoney(api.balance_due),
    oldestDueDate: api.oldest_due_date,
    daysOverdue: api.days_overdue,
    lastPayment: toLastPayment(api.last_payment),
    nextInstallment: toNextInstallment(api.next_installment),
    onTime: { onTime: api.on_time.on_time, total: api.on_time.total },
    leases: api.leases.map(toDebtorLease),
  };
}

export function toReminderBatch({ data, meta }: ApiReminders): ReminderBatch {
  return {
    results: data.map((result) => ({ leaseId: result.lease_id, partyId: result.party_id, status: result.status, remindedOn: result.reminded_on, caseId: result.case_id })),
    counts: meta,
  };
}
