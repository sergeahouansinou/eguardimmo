'use client';

import { Alert, Button } from '@eguardimmo/ui';
import { errorMessage } from '../../locataires/kit';

export function OverviewError({ title, error, onRetry }: { title: string; error: Error; onRetry: () => void }) {
  return (
    <Alert tone="danger" title={title}>
      <span className="[overflow-wrap:anywhere]">{errorMessage(error)}</span>
      <span className="mt-2 flex">
        <Button variant="secondary" size="sm" onClick={onRetry}>Réessayer</Button>
      </span>
    </Alert>
  );
}
