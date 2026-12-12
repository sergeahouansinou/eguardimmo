'use client';

import { Plus } from 'lucide-react';
import { Button, Icon, cx } from '@eguardimmo/ui';
import { AvailabilityLine, PrivacyNote, SupportHeader } from '../components/parts';
import { TicketBoard } from '../components/TicketBoard';
import type { BoardLayout } from '../components/TicketBoard';
import { useSupportConfig } from '../context';

export interface SupportRequestsPageProps {
  layout?: BoardLayout;
  title?: string;
  subtitle?: string;
}

export function SupportRequestsPage({ layout = 'list', title = 'Mes demandes au support', subtitle }: SupportRequestsPageProps) {
  const { copy, routes, Link } = useSupportConfig();
  return (
    <div className="flex min-w-0 flex-col gap-4">
      <SupportHeader
        title={title}
        subtitle={subtitle ?? copy.boardSubtitle}
        actions={
          <Button asChild>
            <Link href={routes.newRequest}>
              <Icon icon={Plus} />
              Nouvelle demande
            </Link>
          </Button>
        }
      />
      <AvailabilityLine />
      <div className={cx('flex min-w-0 flex-col gap-3', layout === 'list' && 'max-w-3xl')}>
        <TicketBoard layout={layout} />
        <PrivacyNote />
      </div>
    </div>
  );
}
