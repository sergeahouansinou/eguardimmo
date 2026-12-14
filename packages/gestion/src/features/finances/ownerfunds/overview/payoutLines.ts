import { exclusionLabel, moneyText } from '../labels';
import type { MandantAccount, Money } from '../model';
import type { PayoutRow } from './schemas';
import { legalText, matches } from './format';

export type PayoutState = PayoutRow['state'];

export interface PayoutLine {
  id: string;
  name: string;
  legal: string;
  mandates: string;
  units: number | null;
  collected: Money | null;
  fees: Money | null;
  net: Money | null;
  bankLast4: string | null;
  scheduledOn: string | null;
  state: PayoutState;
  stateLabel: string;
  tone: 'info' | 'warning' | 'neutral' | 'success';
  batchId: string | null;
  account: MandantAccount | undefined;
}

const BLOCKED_LABEL: Record<NonNullable<PayoutRow['blocked_reason']>, string> = {
  active_hold: 'Retenue active',
  negative_balance: 'Solde négatif',
  no_payout_account: 'Aucun compte de paiement valide',
};

export const STATE_LABEL: Record<PayoutState, string> = {
  to_pay: 'À reverser',
  in_batch: 'Dans un lot',
  pending: 'Virement à exécuter',
  blocked: 'Bloqué',
  nothing_due: 'Rien à reverser',
};

const STATE_TONE: Record<PayoutState, PayoutLine['tone']> = { to_pay: 'info', in_batch: 'neutral', pending: 'info', blocked: 'warning', nothing_due: 'success' };

function stateOf(row: PayoutRow, account: MandantAccount | undefined): Pick<PayoutLine, 'state' | 'stateLabel' | 'tone'> {
  if (row.state === 'blocked' && row.blocked_reason) return { state: row.state, stateLabel: BLOCKED_LABEL[row.blocked_reason], tone: 'warning' };
  if (row.state === 'to_pay' && account?.exclusionReason) return { state: row.state, stateLabel: exclusionLabel[account.exclusionReason], tone: 'warning' };
  return { state: row.state, stateLabel: STATE_LABEL[row.state], tone: STATE_TONE[row.state] };
}

export function payoutLines(overview: readonly PayoutRow[] | null, accounts: readonly MandantAccount[], names: (id: string) => string): PayoutLine[] {
  const byId = new Map(accounts.map((account) => [account.mandantId, account]));
  const source = overview ?? [];
  const known = new Set(source.map((row) => row.mandant.id));
  const rows: PayoutLine[] = source.map((row) => {
    const account = byId.get(row.mandant.id);
    return {
      id: row.mandant.id,
      name: row.mandant.display_name,
      legal: legalText(row.mandant),
      mandates: row.mandates.map((mandate) => mandate.reference).join(', '),
      units: row.unit_count,
      collected: row.collected,
      fees: row.fees,
      net: account?.netPayable ?? null,
      bankLast4: account ? account.bankLast4 : row.bank_last4,
      scheduledOn: row.scheduled_on,
      batchId: row.batch_id,
      account,
      ...stateOf(row, account),
    };
  });
  // Un compte à reverser sans mandat en cours n'est pas dans la vue d'ensemble : il doit rester visible avant d'entrer dans un lot.
  const orphans: PayoutLine[] = accounts
    .filter((account) => !known.has(account.mandantId))
    .map((account) => ({
      id: account.mandantId,
      name: names(account.mandantId),
      legal: overview === null ? '' : 'Sans mandat en cours',
      mandates: '',
      units: null,
      collected: null,
      fees: null,
      net: account.netPayable,
      bankLast4: account.bankLast4,
      scheduledOn: null,
      state: account.exclusionReason === null ? 'to_pay' : 'blocked',
      stateLabel: account.exclusionReason === null ? STATE_LABEL.to_pay : exclusionLabel[account.exclusionReason],
      tone: account.exclusionReason === null ? 'info' : 'warning',
      batchId: null,
      account,
    }));
  return [...rows, ...orphans];
}

export const isReversible = (account: MandantAccount): boolean => account.exclusionReason === null && account.netPayable.amount > 0;

export const AMOUNT_FILTERS = [
  { value: 'positive', label: 'Net positif', test: (amount: number) => amount > 0 },
  { value: 'none', label: 'Net nul ou négatif', test: (amount: number) => amount <= 0 },
] as const;

export const bankText = (last4: string | null): string => (last4 === null ? 'Aucun compte' : `IBAN •••• ${last4}`);

export const amountText = (value: Money | null): string => (value === null ? '—' : moneyText(value));

export interface PayoutFilters {
  q: string;
  field: 'all' | 'mandant' | 'account' | 'reference';
  state: '' | PayoutState;
  mandant: string;
  amount: '' | (typeof AMOUNT_FILTERS)[number]['value'];
  reversible: '' | 'yes' | 'no';
}

function inTab(line: PayoutLine, tab: 'to_pay' | 'blocked', filters: PayoutFilters): boolean {
  if (tab === 'blocked') return line.state === 'blocked';
  if (filters.reversible !== '') return line.account !== undefined && (line.account.exclusionReason === null) === (filters.reversible === 'yes');
  if (filters.state !== '') return line.state === filters.state;
  return line.state !== 'blocked' && line.state !== 'nothing_due';
}

export function filterLines(lines: readonly PayoutLine[], tab: 'to_pay' | 'blocked', filters: PayoutFilters): PayoutLine[] {
  return lines.filter((line) => {
    if (!inTab(line, tab, filters)) return false;
    if (filters.mandant !== '' && line.id !== filters.mandant) return false;
    const range = AMOUNT_FILTERS.find((item) => item.value === filters.amount);
    if (range && !range.test(line.net?.amount ?? 0)) return false;
    const fields = {
      all: [line.name, line.legal, line.mandates, line.bankLast4 ?? ''],
      mandant: [line.name, line.legal],
      account: [line.bankLast4 ?? ''],
      reference: [line.mandates],
    };
    return matches(filters.q, ...fields[filters.field]);
  });
}
