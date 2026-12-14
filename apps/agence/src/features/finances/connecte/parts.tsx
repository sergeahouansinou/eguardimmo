"use client";

import { Alert, Button, Icon } from "@eguardimmo/ui";
import { Building2 } from "lucide-react";
import type { ReactNode } from "react";
import { errorMessage } from "@/features/org/errors";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import type { Overview } from "./queries";

export function OverviewState<T>({ overview, label, children }: { overview: Overview<T>; label: string; children: (data: T) => ReactNode }) {
  if (overview.data === undefined) {
    return overview.error === null ? <LoadingPanel label={label} /> : <QueryFailure error={overview.error} label={label} onRetry={overview.retry} />;
  }
  return (
    <>
      {overview.error === null ? null : (
        <Alert tone="warning" title="Affichage non actualisé">
          <span className="flex flex-wrap items-center gap-2">
            {errorMessage(overview.error)} Les lignes ci-dessous datent du dernier chargement réussi.
            <Button variant="secondary" size="sm" onClick={overview.retry}>Réessayer</Button>
          </span>
        </Alert>
      )}
      {children(overview.data)}
    </>
  );
}

export function UnitPhoto() {
  return (
    <span aria-hidden="true" className="flex size-10 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle">
      <Icon icon={Building2} />
    </span>
  );
}
