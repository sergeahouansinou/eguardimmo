import { z } from "zod";
import { dataSchema, moneySchema } from "@/features/org/schemas";
import { JOURNALS } from "./schemas";

const isoDay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);

const lineApi = z.object({
  id: z.string().min(1),
  entry_id: z.string().min(1),
  reference: z.string(),
  date: isoDay,
  journal: z.enum(JOURNALS),
  label: z.string(),
  debit: moneySchema,
  credit: moneySchema,
  balance: moneySchema,
  match: z.object({ id: z.string().min(1), code: z.string().min(1) }).nullable(),
});

const groupApi = z.object({
  party: z.object({ id: z.string().min(1), name: z.string().nullable() }).nullable(),
  opening_balance: moneySchema,
  lines: z.array(lineApi),
  debit: moneySchema,
  credit: moneySchema,
  closing_balance: moneySchema,
});

const ledgerApi = z.object({
  account: z.object({ id: z.string().min(1), code: z.string(), label: z.string(), role: z.string(), normal_side: z.enum(["debit", "credit"]) }),
  from: isoDay,
  to: isoDay,
  opening_balance: moneySchema,
  groups: z.array(groupApi),
  debit: moneySchema,
  credit: moneySchema,
  closing_balance: moneySchema,
});

export const ledgerSchema = ledgerApi.transform((ledger) => ({
  account: { id: ledger.account.id, code: ledger.account.code, label: ledger.account.label, role: ledger.account.role, normalSide: ledger.account.normal_side },
  from: ledger.from,
  to: ledger.to,
  opening: ledger.opening_balance,
  debit: ledger.debit,
  credit: ledger.credit,
  closing: ledger.closing_balance,
  groups: ledger.groups.map((group) => ({
    party: group.party === null ? null : { id: group.party.id, name: group.party.name ?? "Tiers sans nom" },
    opening: group.opening_balance,
    debit: group.debit,
    credit: group.credit,
    closing: group.closing_balance,
    lines: group.lines.map((line) => ({
      id: line.id,
      entryId: line.entry_id,
      reference: line.reference,
      date: line.date,
      journal: line.journal,
      label: line.label,
      debit: line.debit,
      credit: line.credit,
      balance: line.balance,
      match: line.match,
    })),
  })),
}));
export type Ledger = z.output<typeof ledgerSchema>;
export type LedgerGroup = Ledger["groups"][number];
export type LedgerLine = LedgerGroup["lines"][number];

export const ledgerResponse = dataSchema(ledgerSchema);

export const ledgerMatchResponse = dataSchema(z.object({ id: z.string().min(1), code: z.string().min(1) }));
export type LedgerMatchResult = z.output<typeof ledgerMatchResponse>;

export const emptyResponse = z.unknown();

export interface LedgerInput {
  account: string;
  currency: string;
  from: string;
  to: string;
  party?: string;
}
