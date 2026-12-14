'use client';

import type { Tone } from '@eguardimmo/shell';
import { CircleAlert, CircleCheck, FileText, Mail, Phone } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import type { ReactNode } from 'react';
import { meansLabel, timelineLabel } from '../../../finances/recovery/debtLabels';
import type { DebtorAccount, TimelineEntry } from '../../../finances/recovery/debtModel';
import { moneyText } from '../../../finances/rent/labels';
import { ItemRow, SectionCard } from '../../kit/ItemRow';
import { formatDateFr } from '../../kit/dates';
import { ListLoading, LoadError } from '../../kit/states';

const SHOWN = 4;

interface Activity {
  key: string;
  date: string;
  icon: LucideIcon;
  tone: Tone;
  title: string;
  detail: string;
}

function fromEntry(entry: TimelineEntry, key: string): Activity {
  const detail = [formatDateFr(entry.date), entry.amount ? moneyText(entry.amount) : null, entry.note, entry.reference, entry.author].filter(Boolean).join(' · ');
  if (entry.type === 'installment' || entry.type === 'invoice') {
    return { key, date: entry.date, icon: CircleAlert, tone: 'danger', title: entry.type === 'invoice' ? 'Facture non réglée' : 'Échéance non réglée', detail };
  }
  const icon = entry.type === 'call' ? Phone : entry.type === 'reminder' || entry.type === 'email' ? Mail : FileText;
  const title = entry.kind === 'reminder' ? 'Relance envoyée par notification' : timelineLabel(entry.type);
  return { key, date: entry.date, icon, tone: 'neutral', title, detail };
}

export function activitiesOf(account: DebtorAccount): Activity[] {
  const events = account.leases.flatMap((lease) => lease.timeline.map((entry, index) => fromEntry(entry, `${lease.leaseId}-${String(index)}`)));
  const { lastPayment } = account;
  if (lastPayment) {
    events.push({
      key: 'last-payment',
      date: lastPayment.receivedOn,
      icon: CircleCheck,
      tone: 'success',
      title: 'Paiement reçu',
      detail: [formatDateFr(lastPayment.receivedOn), lastPayment.amount ? moneyText(lastPayment.amount) : null, lastPayment.method ? meansLabel[lastPayment.method] : null].filter(Boolean).join(' · '),
    });
  }
  return events.sort((a, b) => b.date.localeCompare(a.date)).slice(0, SHOWN);
}

export function ActivityCard({ account, isError, aside }: { account: DebtorAccount | undefined; isError: boolean; aside?: ReactNode }) {
  const content = () => {
    if (isError) return <LoadError title="Les activités n’ont pas pu être chargées" />;
    if (!account) return <ListLoading label="Chargement des activités" />;
    const list = activitiesOf(account);
    if (list.length === 0) return <p className="py-3 text-body text-fg-subtle">Aucune activité récente.</p>;
    return (
      <ul>
        {list.map((row) => (
          <ItemRow key={row.key} icon={row.icon} tone={row.tone} title={row.title} detail={row.detail} />
        ))}
      </ul>
    );
  };
  return (
    <SectionCard id="loc-activites" title="Dernières activités" aside={aside}>
      {content()}
    </SectionCard>
  );
}
