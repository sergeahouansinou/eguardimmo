'use client';

import { CircleAlert, LogOut } from 'lucide-react';
import { Button } from '@eguardimmo/ui';
import { useState } from 'react';
import { bauxPaths } from './paths';
import type { Lease, LeaseExit, LeaseExtras } from './schemas';
import { DescriptionList, ItemRow, LinkButton, NoRows, SectionCard } from '../locataires/kit';
import { formatDateFr } from '../locataires/kit/dates';

const PREVIEW = 3;

export function LeaseNextActions({ actions }: { actions: LeaseExtras['actions'] }) {
  const [expanded, setExpanded] = useState(false);
  const shown = expanded ? actions : actions.slice(0, PREVIEW);
  return (
    <SectionCard
      id="bail-actions"
      title="Prochaines actions"
      aside={actions.length > PREVIEW ? <Button variant="ghost" size="sm" onClick={() => { setExpanded((value) => !value); }}>{expanded ? 'Voir moins' : `Tout voir, ${String(actions.length)}`}</Button> : undefined}
    >
      {actions.length === 0 ? (
        <NoRows>Aucune action en attente.</NoRows>
      ) : (
        <ul>
          {shown.map((action) => (
            <ItemRow key={action.id} icon={CircleAlert} tone={action.tone} title={action.title} detail={action.detail} badge={action.badge} />
          ))}
        </ul>
      )}
    </SectionCard>
  );
}

export function LeaseExitPanel({ lease, exit, canExit }: { lease: Lease; exit: LeaseExit | undefined; canExit: boolean }) {
  return (
    <SectionCard
      id="bail-sortie"
      title="Sortie du locataire"
      aside={canExit || lease.status === 'termine' ? <LinkButton href={bauxPaths.exit(lease.id)} size="sm" icon={LogOut}>{exit ? 'Suivre la sortie' : 'Préavis et sortie'}</LinkButton> : undefined}
    >
      {exit ? (
        <DescriptionList
          termWidth="160px"
          items={[
            { term: 'Préavis', detail: `${exit.noticeKind}, reçu le ${formatDateFr(exit.noticeReceivedOn)}` },
            { term: 'Départ', detail: formatDateFr(exit.departure) },
            ...(exit.reason === '' ? [] : [{ term: 'Motif', detail: exit.reason }]),
          ]}
        />
      ) : (
        <NoRows>{lease.status === 'termine' ? 'Bail terminé, aucun préavis enregistré.' : 'Aucun préavis enregistré pour ce bail.'}</NoRows>
      )}
    </SectionCard>
  );
}
