import { z } from 'zod';
import { CURRENCIES } from '../../../../format/money';
import { EXPENSE_SETTLEMENTS } from '../model';

const id = z.guid();
const day = z.iso.date();
const money = z.object({ amount: z.number().int(), currency: z.enum(CURRENCIES) });
const paging = { page: z.number().int(), per_page: z.number().int(), total: z.number().int(), last_page: z.number().int(), as_of: day };
const choices = z.array(z.object({ id, label: z.string() }));
const tally = z.object({ amount: money, count: z.number().int() });
const named = z.object({ id, name: z.string().nullable() });

const expenseRow = z.object({
  source: z.enum(['expense', 'supplier_invoice']),
  id,
  intervention: z.object({ id, title: z.string() }).nullable(),
  date: day,
  due_on: day.nullable(),
  reference: z.string().nullable(),
  supplier: z.object({ id: id.nullable(), name: z.string().nullable() }),
  property: named.nullable(),
  unit: z.object({ id, reference: z.string().nullable() }).nullable(),
  mandant: named.nullable(),
  category: z.object({ id, label: z.string() }),
  amount: money,
  outstanding: money.nullable(),
  recoverable: z.object({ state: z.enum(['none', 'partial', 'full']), amount: money, rubric: z.string().nullable() }).nullable(),
  state: z.enum(['to_approve', 'to_pay', 'paid', 'recorded']),
  settlement: z.enum(EXPENSE_SETTLEMENTS).nullable(),
  lock_version: z.number().int().nullable(),
});

export const expenseOverviewSchema = z.object({
  data: z.array(expenseRow),
  meta: z.object({
    ...paging,
    tabs: z.object({ all: z.number().int(), to_approve: z.number().int(), to_pay: z.number().int(), paid: z.number().int() }),
    kpis: z.object({
      spent: z.object({ month: z.string(), amount: money, count: z.number().int() }),
      to_pay: tally,
      to_approve: tally,
      recoverable: z.object({ month: z.string(), amount: money }),
    }),
    totals: z.object({ amount: money }),
    choices: z.object({ categories: choices, properties: choices, mandants: choices, suppliers: choices }),
  }),
});

const statementRow = z.object({
  id,
  exercise_id: id,
  number: z.string().nullable(),
  lease: z.object({ id, reference: z.string().nullable() }),
  tenant: named.nullable(),
  unit: z.object({ id, reference: z.string().nullable() }).nullable(),
  property: named,
  mandant: named.nullable(),
  period: z.object({ start: day, end: day }),
  provisions: money,
  actual: money,
  balance: money,
  state: z.enum(['draft', 'sent', 'settled']),
  status: z.enum(['computed', 'issued', 'failed']),
  settlement: z.string().nullable(),
  lock_version: z.number().int(),
});

export const statementOverviewSchema = z.object({
  data: z.array(statementRow),
  meta: z.object({
    ...paging,
    year: z.number().int(),
    years: z.array(z.number().int()),
    tabs: z.object({ all: z.number().int(), draft: z.number().int(), sent: z.number().int(), settled: z.number().int() }),
    kpis: z.object({
      statements: z.object({ count: z.number().int(), sent: z.number().int(), settled: z.number().int() }),
      to_claim: tally,
      to_refund: tally,
      drafts: z.object({ count: z.number().int(), units: z.array(z.string()) }),
    }),
    choices: z.object({ properties: choices, mandants: choices }),
  }),
});

export type ExpenseOverview = z.infer<typeof expenseOverviewSchema>;
export type ExpenseOverviewRow = ExpenseOverview['data'][number];
export type StatementOverview = z.infer<typeof statementOverviewSchema>;
export type StatementOverviewRow = StatementOverview['data'][number];

export type ExpenseOverviewQuery = Record<string, string | number | undefined>;
export type StatementOverviewQuery = Record<string, string | number | undefined>;
