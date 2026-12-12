import type { Money } from "@/features/org/schemas";
import { matchesQuery } from "@/lib/text";
import { csvAmount } from "./csv";
import { OTHER_CLASS, classLabel } from "./labels";
import { sideLetter } from "./ledgerView";
import type { Account } from "./schemas";

export type BalanceFilter = "all" | "debit" | "credit" | "none";

export interface AccountFilters {
  query: string;
  classKey: string;
  balance: BalanceFilter;
}

export const NO_ACCOUNT_FILTERS: AccountFilters = { query: "", classKey: "all", balance: "all" };

export const ACCOUNTS_PAGE_SIZE = 25;

export const accountClass = (account: Account): string => (/^\d/.test(account.code) ? account.code.charAt(0) : OTHER_CLASS);

function hasSide(account: Account, side: "D" | "C"): boolean {
  return account.balances.some((balance) => sideLetter(balance, account.normalSide) === side);
}

function balanceMatches(account: Account, filter: BalanceFilter): boolean {
  if (filter === "debit") return hasSide(account, "D");
  if (filter === "credit") return hasSide(account, "C");
  if (filter === "none") return account.balances.every((balance) => balance.amount === 0);
  return true;
}

export function filterAccounts(accounts: readonly Account[], filters: AccountFilters): Account[] {
  return accounts
    .filter((account) => filters.classKey === "all" || accountClass(account) === filters.classKey)
    .filter((account) => balanceMatches(account, filters.balance))
    .filter((account) => matchesQuery(filters.query, account.code, account.label))
    .sort((a, b) => a.code.localeCompare(b.code, "fr", { numeric: true }));
}

export function classOptions(accounts: readonly Account[]): { value: string; label: string }[] {
  return [...new Set(accounts.map(accountClass))].sort().map((key) => ({ value: key, label: classLabel(key) }));
}

export interface AccountClassGroup {
  key: string;
  label: string;
  accounts: Account[];
}

export function groupByClass(accounts: readonly Account[]): AccountClassGroup[] {
  const groups = new Map<string, Account[]>();
  for (const account of accounts) {
    const key = accountClass(account);
    groups.set(key, [...(groups.get(key) ?? []), account]);
  }
  return [...groups].map(([key, members]) => ({ key, label: classLabel(key), accounts: members }));
}

export function accountsCsvRows(accounts: readonly Account[]): string[][] {
  return accounts.flatMap((account) =>
    account.balances.length === 0
      ? [[account.code, account.label, "", "", ""]]
      : account.balances.map((balance) => [
          account.code,
          account.label,
          balance.currency,
          csvAmount({ amount: Math.abs(balance.amount), currency: balance.currency }),
          sideLetter(balance, account.normalSide),
        ]),
  );
}

export interface TrackedBalance {
  role: string;
  label: string;
  hint: string;
  value: Money;
  normalSide: Account["normalSide"];
}

const TRACKED: readonly { role: string; label: string; hint: string }[] = [
  { role: "tenant_receivable", label: "Dettes locataires", hint: "créances sur les locataires" },
  { role: "owner_payable", label: "Dû aux mandants", hint: "à reverser aux mandants" },
  { role: "trust_bank", label: "Banque mandants", hint: "fonds des mandants en banque" },
];

export function trackedBalances(accounts: readonly Account[], currency: string): TrackedBalance[] {
  return TRACKED.flatMap((tracked) => {
    const account = accounts.find((candidate) => candidate.role === tracked.role);
    const value = account?.balances.find((balance) => balance.currency === currency);
    return account === undefined || value === undefined ? [] : [{ ...tracked, hint: `${tracked.hint}, compte ${account.code}`, value, normalSide: account.normalSide }];
  });
}
