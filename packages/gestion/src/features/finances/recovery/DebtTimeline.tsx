'use client';

import { Badge, Icon, cx } from '@eguardimmo/ui';
import type { BadgeTone } from '@eguardimmo/ui';
import { CircleAlert, FileText, Mail, Phone } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import { nextStepLabel, timelineLabel } from './debtLabels';
import type { DebtorLease, TimelineEntry } from './debtModel';
import { moneyText } from '../rent/labels';
import { formatDateFr } from '../../locataires/kit/dates';

interface TimelineRow {
  key: string;
  icon: LucideIcon;
  alert: boolean;
  title: string;
  detail: string;
  badge: { label: string; tone: BadgeTone } | null;
}

const iconOf = (type: TimelineEntry['type']): LucideIcon => {
  if (type === 'call') return Phone;
  if (type === 'reminder' || type === 'email') return Mail;
  return FileText;
};

function rows(lease: DebtorLease): TimelineRow[] {
  let reminder = 0;
  const past = lease.timeline.map((entry, index): TimelineRow => {
    const key = `${entry.date}-${String(index)}`;
    if (entry.type === 'installment' || entry.type === 'invoice') {
      const subject = entry.type === 'invoice' ? `Facture ${entry.reference ?? ''}`.trim() : 'Échéance';
      return {
        key,
        icon: CircleAlert,
        alert: true,
        title: `${subject} non réglée`,
        detail: [formatDateFr(entry.date), entry.amount ? `${moneyText(entry.amount)} restant dus` : null].filter(Boolean).join(' · '),
        badge: { label: 'Impayé', tone: 'danger' },
      };
    }
    if (entry.type === 'reminder') reminder += 1;
    return {
      key,
      icon: iconOf(entry.type),
      alert: false,
      title: entry.kind === 'reminder' ? 'Relance envoyée par notification' : timelineLabel(entry.type),
      detail: [formatDateFr(entry.date), entry.note, entry.reference, entry.author].filter(Boolean).join(' · '),
      badge: entry.type === 'reminder' ? { label: `Relance ${String(reminder)}`, tone: 'neutral' } : null,
    };
  });
  if (lease.nextStep === null) return past;
  return [...past, { key: 'next', icon: FileText, alert: false, title: nextStepLabel[lease.nextStep], detail: 'Prochaine étape', badge: { label: 'À faire', tone: 'info' } }];
}

export function DebtTimeline({ lease }: { lease: DebtorLease }) {
  const list = rows(lease);
  return (
    <section aria-labelledby="debt-timeline" className="flex min-w-0 flex-col gap-2 rounded-lg border border-line bg-surface px-4 py-3">
      <h2 id="debt-timeline" className="text-block-title text-fg">Chronologie du dossier</h2>
      {list.length === 0 ? (
        <p className="py-3 text-body text-fg-subtle">Aucun événement.</p>
      ) : (
        <ol>
          {list.map((row) => (
            <li key={row.key} className="flex min-w-0 items-center gap-2.5 border-t border-line py-2 first:border-t-0">
              <span aria-hidden="true" className={cx('inline-flex size-7 shrink-0 items-center justify-center rounded-md', row.alert ? 'bg-danger text-danger-fg' : 'bg-muted text-fg-muted')}>
                <Icon icon={row.icon} />
              </span>
              <span className="flex min-w-0 flex-1 flex-col">
                <b className="text-body-strong text-fg">{row.title}</b>
                <span className="text-caption text-fg-subtle [overflow-wrap:anywhere]">{row.detail}</span>
              </span>
              {row.badge ? <Badge tone={row.badge.tone}>{row.badge.label}</Badge> : null}
            </li>
          ))}
        </ol>
      )}
    </section>
  );
}
