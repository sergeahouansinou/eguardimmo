import type { Money } from "@/features/org/schemas";

export function csvAmount(money: Money): string {
  const digits = money.currency === "XOF" ? 0 : 2;
  return (money.amount / 10 ** digits).toFixed(digits).replace(".", ",");
}

export function csvAmountOrBlank(money: Money): string {
  return money.amount === 0 ? "" : csvAmount(money);
}
