"use client";

import { Alert, Card, CardHeader, CardTitle, ProgressBar, Skeleton } from "@eguardimmo/ui";
import { USAGE_LABELS, usagePercent, usageValue } from "./format";
import type { useBillingUsage } from "./queries";

const MAIN_FEATURES: readonly string[] = ["properties", "users", "storage_mb", "signatures_monthly"];

const rank = (feature: string): number => {
  const index = MAIN_FEATURES.indexOf(feature);
  return index === -1 ? MAIN_FEATURES.length : index;
};

export function UsageCard({ usage }: { usage: ReturnType<typeof useBillingUsage> }) {
  const lines = (usage.data ?? [])
    .filter((line) => line.feature in USAGE_LABELS && (MAIN_FEATURES.includes(line.feature) || line.limit !== null))
    .sort((a, b) => rank(a.feature) - rank(b.feature));
  return (
    <Card role="region" aria-label="Utilisation">
      <CardHeader>
        <CardTitle as="h2">Utilisation</CardTitle>
      </CardHeader>
      {usage.isError ? <Alert tone="warning">L’utilisation de la formule n’a pas pu être chargée.</Alert> : null}
      {usage.isPending ? <Skeleton className="h-24" /> : null}
      <ul className="flex flex-col gap-2">
        {lines.map((line) => (
          <li key={line.feature} className="flex flex-col gap-1">
            <div className="flex items-baseline justify-between gap-2 text-body">
              <span className="text-fg-muted">{USAGE_LABELS[line.feature]}</span>
              <span className="text-fg">{usageValue(line)}</span>
            </div>
            {line.limit === null ? null : <ProgressBar value={usagePercent(line)} label={`${USAGE_LABELS[line.feature] ?? line.feature} : ${String(usagePercent(line))} % utilisé`} />}
          </li>
        ))}
      </ul>
    </Card>
  );
}
