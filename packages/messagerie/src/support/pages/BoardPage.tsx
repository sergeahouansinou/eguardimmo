'use client';

import { Plus } from 'lucide-react';
import { Button, Icon, PageHeader, cx } from '@eguardimmo/ui';
import { AvailabilityLine, PrivacyNote, SupportHeader } from '../components/parts';
import { TicketBoard } from '../components/TicketBoard';
import type { BoardLayout } from '../components/TicketBoard';
import type { TicketViewsSlot } from '../components/TicketTable';
import { useSupportConfig } from '../context';
import { useSupportTickets } from '../queries';

export interface SupportRequestsPageProps {
  layout?: BoardLayout;
  title?: string;
  subtitle?: string;
  savedViews?: TicketViewsSlot;
}

export function SupportRequestsPage({ layout = 'list', title = 'Mes demandes au support', subtitle, savedViews }: SupportRequestsPageProps) {
  const { copy, routes, Link } = useSupportConfig();
  const tickets = useSupportTickets();
  const actions = (
    <Button asChild>
      <Link href={routes.newRequest}>
        <Icon icon={Plus} />
        Nouvelle demande
      </Link>
    </Button>
  );
  return (
    <div className="flex min-w-0 flex-col gap-4">
      {layout === 'table' ? (
        <PageHeader breadcrumb={[{ label: title }]} title={title} count={tickets.data?.length} subtitle={subtitle ?? copy.boardSubtitle} actions={actions} />
      ) : (
        <SupportHeader title={title} subtitle={subtitle ?? copy.boardSubtitle} actions={actions} />
      )}
      <AvailabilityLine />
      <div className={cx('flex min-w-0 flex-col gap-3', layout === 'list' && 'max-w-3xl')}>
        <TicketBoard layout={layout} savedViews={savedViews} />
        <PrivacyNote />
      </div>
    </div>
  );
}
