import { agenceRoutes } from "@/espace/routes";
import { formatMoney } from "@/features/shared/money";
import { accountsSchema, subAccountsSchema } from "./schemas";
import { ITEMS_LIMIT, plural } from "./searchKit";
import type { Get } from "./searchKit";
import type { SearchGroup } from "@eguardimmo/shell";

export async function ledgerGroups(get: Get, term: string): Promise<SearchGroup[]> {
  const accounts = (await get(accountsSchema, "/accounting/accounts")).data;
  const tenants = accounts.find((account) => account.role === "tenant_receivable");
  if (!tenants) return [];
  const pages = await Promise.all(
    tenants.balances.map((balance) => get(subAccountsSchema, `/accounting/accounts/${tenants.id}/parties`, { q: term, currency: balance.currency, per_page: ITEMS_LIMIT })),
  );
  const rows = pages.flatMap((page) => page.data);
  const hits = rows.map((row) => {
    const { amount, currency } = row.balance;
    const side = amount === 0 ? "soldé" : `solde ${formatMoney(Math.abs(amount), currency)} ${amount > 0 ? "débiteur" : "créditeur"}`;
    return {
      id: `${row.party.id}:${currency}`,
      label: `${tenants.code} · ${row.party.name ?? "Tiers"}`,
      detail: `${plural(row.lines, "écriture", "écritures")} · ${side}`,
      href: `${agenceRoutes.grandLivre}?compte=${tenants.id}`,
    };
  });
  return [{ id: "ecritures", label: "Grand livre", chip: { label: "Écritures", count: rows.reduce((total, row) => total + row.lines, 0) }, hits }];
}
