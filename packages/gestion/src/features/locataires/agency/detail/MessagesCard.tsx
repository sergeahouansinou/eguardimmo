'use client';

import { Button } from '@eguardimmo/ui';
import { MessageSquare } from 'lucide-react';
import { ItemRow, SectionCard } from '../../kit/ItemRow';
import { LinkButton } from '../../kit/PageHeader';
import { formatDateFr } from '../../kit/dates';
import { links } from '../../kit/links';
import { ListLoading, LoadError } from '../../kit/states';
import type { TenantDetail } from '../api/schemas';
import { useTenantThreads } from '../hooks';

export interface MessagesCardProps {
  tenant: TenantDetail;
  limit?: number;
  onSeeAll?: () => void;
}

export function MessagesCard({ tenant, limit, onSeeAll }: MessagesCardProps) {
  const query = useTenantThreads(tenant.id, tenant.lease?.id ?? null);

  const content = () => {
    if (query.isError) return <LoadError title="Les messages n’ont pas pu être chargés" />;
    if (!query.data) return <ListLoading label="Chargement des messages" />;
    if (query.data.length === 0) return <p className="py-3 text-body text-fg-subtle">Aucun message échangé.</p>;
    return (
      <ul>
        {query.data.slice(0, limit).map((thread) => (
          <ItemRow
            key={thread.id}
            icon={MessageSquare}
            tone={thread.awaiting_reply ? 'info' : 'neutral'}
            title={thread.subject ?? thread.preview}
            detail={[formatDateFr(thread.last_message_at), thread.last_author_name, thread.subject ? thread.preview : null].filter(Boolean).join(' · ')}
            {...(thread.awaiting_reply ? { badge: { label: 'À répondre', tone: 'warning' as const } } : {})}
            trailing={
              <LinkButton href={`/messages/fil/${thread.id}`} variant="link" size="sm">
                Ouvrir
              </LinkButton>
            }
          />
        ))}
      </ul>
    );
  };

  return (
    <SectionCard
      id="loc-messages"
      title="Derniers messages"
      aside={
        onSeeAll ? (
          <Button variant="link" size="sm" onClick={onSeeAll}>
            {`Tout voir, ${String(tenant.counts.messages)}`}
          </Button>
        ) : (
          <LinkButton href={links.newMessage(tenant.id)} variant="link" size="sm">
            Nouveau message
          </LinkButton>
        )
      }
    >
      {content()}
    </SectionCard>
  );
}
