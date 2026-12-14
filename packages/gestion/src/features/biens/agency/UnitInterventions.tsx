'use client';

import { Badge, Button, Icon } from '@eguardimmo/ui';
import { Wrench } from 'lucide-react';
import { CursorPager, useCursorPages } from '../../finances/rent/CursorPager';
import { useInterventions } from '../../maintenance/hooks';
import { statusBadge } from '../../maintenance/labels';
import type { Intervention, Responsibility } from '../../maintenance/model';
import { ErrorPanel, SkeletonRows } from '../components/QueryState';
import { useBiensEnvironment } from '../environment';
import { formatDate } from '../lib/dates';
import { exactMoney } from './format';

const RECENT = 3;
const PAGE = 25;

const BEARER: Record<Responsibility, string | null> = {
  owner: 'à la charge du mandant',
  tenant: 'à la charge du locataire',
  shared: 'charge partagée',
  undetermined: null,
};

function caption(item: Intervention): string {
  return [
    formatDate(item.completedOn ?? item.reportedOn),
    item.estimatedAmount ? `estimation ${exactMoney(item.estimatedAmount)}` : null,
    BEARER[item.responsibility],
  ]
    .filter(Boolean)
    .join(' · ');
}

function InterventionList({ items }: { items: readonly Intervention[] }) {
  const { Link } = useBiensEnvironment();
  return (
    <ul className="flex flex-col">
      {items.map((item) => (
        <li key={item.id} className="flex min-h-11 items-center gap-2 border-t border-line py-2 first:border-t-0">
          <span className="inline-flex size-7 shrink-0 items-center justify-center rounded-md bg-muted text-fg-muted">
            <Icon icon={Wrench} />
          </span>
          <span className="flex min-w-0 flex-1 flex-col">
            <Link href={`/interventions/${item.id}`} className="text-body font-medium text-fg hover:underline">
              {item.title}
            </Link>
            <span className="text-caption text-fg-subtle">{caption(item)}</span>
          </span>
          <Badge tone={statusBadge[item.status].tone}>{statusBadge[item.status].label}</Badge>
        </li>
      ))}
    </ul>
  );
}

const empty = <p className="text-body text-fg-muted">Aucune intervention sur ce bien.</p>;
const failure = <ErrorPanel title="Les interventions n’ont pas pu être chargées" />;

export function RecentInterventions({ unitId }: { unitId: string }) {
  const query = useInterventions({ unitId, perPage: RECENT });
  if (query.isError) return failure;
  if (!query.data) return <SkeletonRows rows={2} label="Chargement des interventions" />;
  return query.data.items.length === 0 ? empty : <InterventionList items={query.data.items} />;
}

export function AllInterventions({ unitId }: { unitId: string }) {
  const { Link } = useBiensEnvironment();
  const pages = useCursorPages();
  const query = useInterventions({ unitId, perPage: PAGE, cursor: pages.cursor });
  if (query.isError) return failure;
  if (!query.data) return <SkeletonRows rows={4} label="Chargement des interventions" />;
  return (
    <>
      <Button variant="secondary" size="sm" asChild className="self-end">
        <Link href="/interventions/nouvelle">Créer une intervention</Link>
      </Button>
      {query.data.items.length === 0 ? empty : <InterventionList items={query.data.items} />}
      <CursorPager pages={pages} nextCursor={query.data.nextCursor} label="Pagination des interventions" />
    </>
  );
}
