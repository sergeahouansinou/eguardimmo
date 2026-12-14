import { Badge, Icon, cx } from '@eguardimmo/ui';
import type { BadgeTone } from '@eguardimmo/ui';
import { toneTile } from '@eguardimmo/shell';
import type { Tone } from '@eguardimmo/shell';
import { CalendarDays, Camera, Check, CircleDot, FileText, HardHat, MessageSquare, ShieldCheck } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import { NoRows, SectionCard } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { CommentForm } from '../cards/TimelineCard';
import { actorLabel, eventText, isTerminal, moneyText } from '../labels';
import type { InterventionDetail, InterventionEvent, Money } from '../model';
import { ceilingExcess } from '../quoteView';

interface Entry {
  key: string;
  icon: LucideIcon;
  tone: Tone;
  title: string;
  detail: string;
  text?: string | null;
  pill?: { label: string; tone: BadgeTone };
  event?: InterventionEvent;
}

const look = (kind: string): { icon: LucideIcon; tone: Tone } => {
  if (kind.startsWith('quote_')) return { icon: FileText, tone: 'warning' };
  if (kind.startsWith('approval') || kind === 'approved') return { icon: ShieldCheck, tone: 'success' };
  if (kind.startsWith('visit_')) return { icon: CalendarDays, tone: 'info' };
  if (kind === 'supplier_assigned') return { icon: HardHat, tone: 'info' };
  if (kind.startsWith('file_')) return { icon: Camera, tone: 'neutral' };
  if (kind === 'comment') return { icon: MessageSquare, tone: 'neutral' };
  if (kind === 'completed' || kind === 'closed') return { icon: Check, tone: 'success' };
  return { icon: CircleDot, tone: 'neutral' };
};

function entries(intervention: InterventionDetail, ceiling: Money | null): Entry[] {
  const pending = isTerminal(intervention.status) ? undefined : intervention.quotes.filter((quote) => quote.status === 'received').at(-1);
  const lastRecorded = [...intervention.events].reverse().find((event) => event.kind === 'quote_recorded');
  const items: Entry[] = [...intervention.events].reverse().map((event) => {
    const quote = pending && event.id === lastRecorded?.id ? pending : undefined;
    return {
      key: event.id,
      ...look(event.kind),
      title: quote ? `Devis reçu, ${moneyText(quote.totalGross)} TTC` : eventText(event.kind),
      detail: [formatDateFr(event.createdAt), quote?.supplierName ?? actorLabel[event.actorKind]].join(' · '),
      text: event.text,
      pill: quote ? { label: 'À soumettre', tone: 'warning' } : undefined,
      event,
    };
  });
  const needsApproval = pending !== undefined && ceiling !== null && ceilingExcess(pending.totalGross, ceiling) !== null;
  if (needsApproval) {
    items.push({ key: 'approval-next', icon: ShieldCheck, tone: 'neutral', title: 'Accord du mandant', detail: 'En attente de la soumission du devis', pill: { label: 'À venir', tone: 'neutral' } });
  }
  return items;
}

export function AgencyTimeline({ intervention, canComment, ceiling }: { intervention: InterventionDetail; canComment: boolean; ceiling: Money | null }) {
  const items = entries(intervention, ceiling);
  return (
    <SectionCard id="journal" title="Suivi">
      {items.length === 0 ? <NoRows>Aucun événement.</NoRows> : null}
      <ol className="flex flex-col">
        {items.map((item) => (
          <li key={item.key} className="flex items-start gap-2.5 border-t border-line py-2 first:border-t-0">
            <span aria-hidden="true" className={cx('inline-flex size-7 shrink-0 items-center justify-center rounded-md', toneTile[item.tone])}>
              <Icon icon={item.icon} />
            </span>
            <span className="flex min-w-0 flex-1 flex-col">
              <b className="text-body-strong text-fg">{item.title}</b>
              <span className="text-caption text-fg-subtle">{item.detail}</span>
              {item.text ? <span className="text-body text-fg [overflow-wrap:anywhere]">{item.text}</span> : null}
            </span>
            <span className="flex flex-wrap items-center justify-end gap-1">
              {item.event?.visibleToTenant ? <Badge tone="info">Locataire</Badge> : null}
              {item.event?.visibleToOwner ? <Badge tone="success">Mandant</Badge> : null}
              {item.pill ? <Badge tone={item.pill.tone}>{item.pill.label}</Badge> : null}
            </span>
          </li>
        ))}
      </ol>
      {canComment ? <div className="border-t border-line pt-3"><CommentForm intervention={intervention} /></div> : null}
    </SectionCard>
  );
}
