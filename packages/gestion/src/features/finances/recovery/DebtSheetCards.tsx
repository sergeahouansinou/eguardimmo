'use client';

import { Button, Icon } from '@eguardimmo/ui';
import { CalendarClock, Mail, ShieldCheck } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import type { ReactNode } from 'react';
import { plural, tenantLabel } from './debtLabels';
import type { DebtCase, DebtorAccount, DebtorLease } from './debtModel';
import { recoveryPaths } from './paths';
import { moneyText } from '../rent/labels';
import { DescriptionList, LinkButton } from '../../locataires/kit';
import { bauxPaths } from '../../baux/paths';

export function DebtSheetAside({ account, lease }: { account: DebtorAccount; lease: DebtorLease }) {
  const unit = lease.unit;
  return (
    <section aria-labelledby="debt-file" className="flex min-w-0 flex-col gap-2 rounded-lg border border-line bg-surface px-4 py-3">
      <h2 id="debt-file" className="text-block-title text-fg">Dossier</h2>
      <DescriptionList
        termWidth="90px"
        items={[
          { term: 'Locataire', detail: tenantLabel(account.partyName) },
          { term: 'Lot', detail: unit ? `${unit.reference}, ${unit.address.line1}` : '—' },
          { term: 'Mandant', detail: lease.mandant?.name ?? '—' },
          { term: 'Loyer', detail: lease.rent ? `${moneyText(lease.rent.rent)} + ${moneyText(lease.rent.charges)} de charges` : '—' },
          { term: 'Dépôt', detail: lease.depositHeld.amount > 0 ? `${moneyText(lease.depositHeld)}, détenu` : 'Aucun dépôt détenu' },
        ]}
      />
    </section>
  );
}

function ActionRow({ icon, title, detail, action }: { icon: LucideIcon; title: string; detail: string; action?: ReactNode }) {
  return (
    <li className="flex min-w-0 flex-wrap items-center gap-2.5 rounded-md border border-line px-3 py-2">
      <span aria-hidden="true" className="inline-flex size-7 shrink-0 items-center justify-center rounded-md bg-muted text-fg-muted">
        <Icon icon={icon} />
      </span>
      <span className="flex min-w-0 flex-1 flex-col">
        <b className="text-body-strong text-fg">{title}</b>
        <span className="text-caption text-fg-subtle">{detail}</span>
      </span>
      {action}
    </li>
  );
}

export function DebtSheetActions({
  lease,
  activeCase,
  writable,
  onOpenCase,
  onFormalNotice,
}: {
  lease: DebtorLease;
  activeCase: DebtCase | null;
  writable: boolean;
  onOpenCase: () => void;
  onFormalNotice: () => void;
}) {
  const owed = lease.outstanding.amount > 0;
  const canOpen = writable && owed && activeCase === null;
  const openButton = (label: string) =>
    canOpen ? (
      <Button variant="secondary" size="sm" aria-label={`Ouvrir un dossier, ${label}`} onClick={onOpenCase}>Ouvrir un dossier</Button>
    ) : null;
  const guarantors = lease.guarantors;
  return (
    <section aria-labelledby="debt-actions" className="flex min-w-0 flex-col gap-2 rounded-lg border border-line bg-surface px-4 py-3">
      <h2 id="debt-actions" className="text-block-title text-fg">Actions possibles</h2>
      <ul className="grid min-w-0 grid-cols-1 gap-2 lg:grid-cols-3">
        <ActionRow
          icon={CalendarClock}
          title="Plan d’apurement"
          detail={activeCase ? 'Se suit depuis le dossier de recouvrement' : 'Demande un dossier de recouvrement'}
          action={activeCase ? <LinkButton href={recoveryPaths.case(activeCase.id)} size="sm">Voir le dossier</LinkButton> : openButton('plan d’apurement')}
        />
        <ActionRow
          icon={Mail}
          title="Mise en demeure"
          detail="Courrier recommandé, à inscrire au carnet du dossier"
          action={activeCase && writable ? <Button variant="secondary" size="sm" onClick={onFormalNotice}>Consigner</Button> : openButton('mise en demeure')}
        />
        {guarantors === null ? null : (
          <ActionRow
            icon={ShieldCheck}
            title="Contacter le garant"
            detail={guarantors.length === 0 ? 'Aucun garant au bail' : `${plural(guarantors.length, 'garant', 'garants')} : ${guarantors.map((guarantor) => guarantor.name ?? 'inconnu').join(', ')}`}
            action={<LinkButton href={bauxPaths.detail(lease.leaseId)} size="sm">Voir le bail</LinkButton>}
          />
        )}
      </ul>
    </section>
  );
}
