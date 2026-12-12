'use client';

import { Camera, Home } from 'lucide-react';
import { Badge, Card, Icon } from '@eguardimmo/ui';
import { useBiensEnvironment } from '../../environment';
import { formatArea } from '../../lib/amount';
import { LOT_TYPE_LABELS, lotStatusBadge } from '../../lib/labels';
import { biensPaths } from '../../paths';
import type { LotRow, LotsData } from '../../schemas/lots';
import { formatMoney } from '../../../../format/money';

function Cover({ lot }: { lot: LotRow }) {
  const count = lot.photoCount ?? 0;
  return (
    <div className="relative aspect-[4/3] w-full overflow-hidden rounded-md bg-muted">
      {lot.coverUrl ? (
        <img src={lot.coverUrl} alt={`Couverture de ${lot.name}`} crossOrigin="use-credentials" loading="lazy" className="size-full object-cover" />
      ) : (
        <div className="flex size-full items-center justify-center text-fg-subtle">
          <Icon icon={Home} size={32} />
          <span className="sr-only">Aucune photo pour {lot.name}</span>
        </div>
      )}
      <span className="absolute bottom-1.5 left-1.5 inline-flex items-center gap-1 rounded-full bg-surface/90 px-2 py-0.5 text-caption text-fg">
        <Icon icon={Camera} size={14} />
        {count}
        <span className="sr-only">{count > 1 ? ' photos' : ' photo'}</span>
      </span>
    </div>
  );
}

export function LotsGallery({ lots, currency }: { lots: readonly LotRow[]; currency: LotsData['currency'] }) {
  const { Link } = useBiensEnvironment();
  return (
    <ul aria-label="Galerie des lots" className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
      {lots.map((lot) => {
        const status = lotStatusBadge(lot);
        return (
          <li key={lot.id} className="min-w-0">
            <Card className="h-full">
              <Link href={biensPaths.lot(lot.id)} className="flex flex-col gap-2 rounded-md focus-visible:outline-2 focus-visible:outline-offset-2">
                <Cover lot={lot} />
                <span className="flex items-start justify-between gap-2">
                  <span className="min-w-0 break-words text-block-title text-fg">{lot.name}</span>
                  <Badge tone={status.tone}>{status.label}</Badge>
                </span>
                <span className="text-caption text-fg-subtle">
                  {LOT_TYPE_LABELS[lot.type]}
                  {lot.surface === null ? '' : `, ${formatArea(lot.surface)}`}
                  {` · ${lot.immeubleName}`}
                </span>
              </Link>
              <div className="flex items-baseline justify-between gap-2 text-body">
                <span className="min-w-0 truncate text-fg-muted">{lot.tenant?.name ?? 'Sans locataire'}</span>
                <span className="shrink-0 font-medium text-fg">{lot.rent === null ? '—' : `${formatMoney(lot.rent, currency)} / mois`}</span>
              </div>
            </Card>
          </li>
        );
      })}
    </ul>
  );
}
