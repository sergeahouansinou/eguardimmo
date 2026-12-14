'use client';

import { Badge, Checkbox, Icon } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { Camera, MapPin, User } from 'lucide-react';
import { useBiensEnvironment } from '../environment';
import { biensPaths } from '../paths';
import type { PortfolioRow } from './api/schemas';
import { addressLine, exactMoney, lettingLabel, statePill, tenantNames, unitSummary } from './format';
import { usePortfolioSource } from './source';
import { Thumb } from './Thumb';

function Card({ row, visible, selection }: { row: PortfolioRow; visible: readonly string[]; selection: Selection }) {
  const { Link } = useBiensEnvironment();
  const source = usePortfolioSource();
  const { id, reference, cover_photo_id: cover, photo_count: photos } = row.unit;
  const shows = (column: string) => visible.includes(column);
  const pill = statePill(row);
  const people = [shows('tenant') ? tenantNames(row) || 'Sans locataire' : null, shows('letting') && row.lease?.letting ? lettingLabel(row) : null].filter(Boolean).join(' · ');
  const name = `${reference} · ${unitSummary(row)}`;
  return (
    <article aria-label={reference} className="flex min-w-0 flex-col overflow-hidden rounded-lg border border-line bg-surface">
      <div className="relative">
        <Link href={biensPaths.lot(id)} aria-label={`Ouvrir la fiche de ${reference}`} className="block">
          <Thumb url={cover ? source.photoUrl(id, cover) : null} className="aspect-[4/3] w-full" />
        </Link>
        {photos > 0 ? (
          <span className="pointer-events-none absolute right-1.5 bottom-1.5 inline-flex h-5 items-center gap-1 rounded-full bg-nav/75 px-1.5 text-[11px] leading-5 font-semibold text-nav-fg">
            <Icon icon={Camera} size={14} />
            <span className="sr-only">Photos : </span>
            {photos}
          </span>
        ) : null}
        {shows('state') ? (
          <span className="absolute top-2 left-2">
            <Badge tone={pill.tone}>{pill.label}</Badge>
          </span>
        ) : null}
        <span className="absolute top-2 right-2 inline-flex size-7 items-center justify-center rounded-md bg-surface/90">
          <Checkbox label={`Sélectionner ${reference}`} hideLabel checked={selection.isSelected(id)} onChange={() => { selection.toggle(id); }} />
        </span>
      </div>
      <div className="flex min-w-0 flex-col gap-0.5 px-3 pt-2.5 pb-3">
        <b className="truncate text-body font-semibold text-fg">
          <Link href={biensPaths.lot(id)} className="hover:underline">
            {name}
          </Link>
        </b>
        {shows('address') ? (
          <span className="flex min-w-0 items-center gap-1 text-[13px] leading-[18px] text-fg-muted">
            <Icon icon={MapPin} size={14} className="shrink-0 text-fg-subtle" />
            <span className="truncate">{addressLine(row)}</span>
          </span>
        ) : null}
        {people ? (
          <span className="flex min-w-0 items-center gap-1 text-[13px] leading-[18px] text-fg-muted">
            <Icon icon={User} size={14} className="shrink-0 text-fg-subtle" />
            <span className="truncate">{people}</span>
          </span>
        ) : null}
      </div>
      <div className="mt-auto flex items-center justify-between gap-2 border-t border-line px-3 py-2.5 text-body font-semibold text-fg tabular-nums">
        <span>
          {shows('rent') && row.rent ? (
            <>
              {exactMoney(row.rent.total)}
              <span className="text-caption text-fg-subtle"> / mois</span>
            </>
          ) : null}
        </span>
        {shows('debt') ? (
          row.debt ? (
            <span className="text-caption font-semibold text-fg-danger">{`Dette ${exactMoney(row.debt.amount)}`}</span>
          ) : (
            <span className="text-caption text-fg-subtle">{row.lease ? 'À jour' : 'Vacant'}</span>
          )
        ) : null}
      </div>
    </article>
  );
}

export function PortfolioGallery({ rows, visible, selection }: { rows: readonly PortfolioRow[]; visible: readonly string[]; selection: Selection }) {
  return (
    <div className="grid grid-cols-1 gap-4 p-4 sm:grid-cols-2 xl:grid-cols-4">
      {rows.map((row) => (
        <Card key={row.unit.id} row={row} visible={visible} selection={selection} />
      ))}
    </div>
  );
}
