import { totalSchema, mandantTotalSchema } from "./schemas";
import { plural } from "./searchKit";
import type { Get } from "./searchKit";

export async function searchSummary(get: Get, accounting: boolean): Promise<string | null> {
  const one = { per_page: 1 };
  const [units, tenants, mandants] = await Promise.allSettled([
    get(totalSchema, "/reporting/portfolio", one),
    get(totalSchema, "/reporting/tenants", one),
    get(mandantTotalSchema, "/reporting/mandants", one),
  ]);
  const counts = [
    units.status === "fulfilled" ? plural(units.value.meta.total, "bien", "biens") : null,
    tenants.status === "fulfilled" ? plural(tenants.value.meta.total, "locataire", "locataires") : null,
    mandants.status === "fulfilled" ? plural(mandants.value.kpis.mandants.total, "mandant", "mandants") : null,
  ].filter((count) => count !== null);
  if (counts.length === 0) return null;
  const parts = accounting ? [...counts, "le grand livre"] : counts;
  const last = parts.pop();
  return `Recherche dans ${parts.length > 0 ? `${parts.join(", ")} et ` : ""}${last ?? ""}`;
}
