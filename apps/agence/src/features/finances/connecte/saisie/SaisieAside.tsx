"use client";

import { Alert, Card, CardTitle, Skeleton } from "@eguardimmo/ui";
import type { CollectionPreview } from "../schemas";
import { amount } from "../shared";
import { outcomeText } from "./preview";

export interface SaisieAsideProps {
  chosen: boolean;
  preview: CollectionPreview | null;
  unavailable: string | null;
}

function Line({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex items-baseline justify-between gap-3 border-b border-line py-2 last:border-b-0">
      <dt className="min-w-0 text-fg-muted">{label}</dt>
      <dd className="shrink-0 font-semibold text-fg tabular-nums">{value}</dd>
    </div>
  );
}

function Outcome({ preview }: { preview: CollectionPreview }) {
  const outcome = outcomeText(preview);
  const owner = preview.mandant?.name;
  return (
    <>
      <Alert tone={outcome.tone}>{outcome.text}</Alert>
      <dl className="text-body">
        {preview.advance.amount > 0 ? <Line label="Conservé en avance" value={amount(preview.advance)} /> : null}
        {preview.fees === null ? null : <Line label="Honoraires retenus (estimation)" value={amount(preview.fees.amount)} />}
        {preview.owner_share === null || !owner ? null : <Line label={`À reverser à ${owner}`} value={amount(preview.owner_share)} />}
      </dl>
      {preview.fees === null && preview.mandant !== null ? <p className="text-caption text-fg-subtle">Les honoraires ne sont pas calculables pour ce paiement.</p> : null}
    </>
  );
}

export function SaisieAside({ chosen, preview, unavailable }: SaisieAsideProps) {
  return (
    <Card className="gap-3">
      <CardTitle as="h2">Après l’enregistrement</CardTitle>
      <div aria-live="polite" className="flex flex-col gap-3">
        {!chosen ? <p className="text-body text-fg-muted">Choisissez le locataire pour voir l’effet du paiement.</p> : null}
        {chosen && preview !== null ? <Outcome preview={preview} /> : null}
        {chosen && preview === null && unavailable !== null ? <Alert tone="warning" title="Simulation indisponible">{unavailable}</Alert> : null}
        {chosen && preview === null && unavailable === null ? <div role="status" aria-label="Calcul en cours"><Skeleton shape="block" className="h-24" /></div> : null}
      </div>
    </Card>
  );
}
