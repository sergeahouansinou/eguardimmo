import { formatMoney } from "@/features/org/format";
import type { Money } from "@/features/org/schemas";
import { csvAmountOrBlank } from "./csv";
import type { Ledger, LedgerGroup } from "./ledgerSchemas";

export function sideLetter(balance: Money, normalSide: "debit" | "credit"): string {
  if (balance.amount === 0) return "";
  const debit = normalSide === "debit" ? balance.amount > 0 : balance.amount < 0;
  return debit ? "D" : "C";
}

export function balanceText(balance: Money, normalSide: "debit" | "credit"): string {
  const letter = sideLetter(balance, normalSide);
  return `${formatMoney({ amount: Math.abs(balance.amount), currency: balance.currency })}${letter === "" ? "" : ` ${letter}`}`;
}

export function ledgerCsvRows(ledger: Ledger, groups: readonly LedgerGroup[]): string[][] {
  return groups.flatMap((group) =>
    group.lines.map((line) => [
      group.party?.name ?? "",
      line.date,
      line.journal,
      line.reference,
      line.label,
      csvAmountOrBlank(line.debit),
      csvAmountOrBlank(line.credit),
      balanceText(line.balance, ledger.account.normalSide),
      line.match?.code ?? "",
    ]),
  );
}
