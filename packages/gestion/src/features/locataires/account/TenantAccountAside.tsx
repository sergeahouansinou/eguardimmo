'use client';

import { Button } from '@eguardimmo/ui';
import type { ReactNode } from 'react';
import { nextStepLabel, plural } from '../../finances/recovery/debtLabels';
import type { DebtorAccount, DebtorLease, DebtReceivable } from '../../finances/recovery/debtModel';
import { recoveryPaths } from '../../finances/recovery/paths';
import { moneyText } from '../../finances/rent/labels';
import { DescriptionList, LinkButton } from '../kit';
import { formatDateFr } from '../kit/dates';

function Block({ id, title, children }: { id: string; title: string; children: ReactNode }) {
  return (
    <section aria-labelledby={id} className="flex min-w-0 flex-col gap-2 rounded-lg border border-line bg-surface px-4 py-3">
      <h2 id={id} className="text-block-title text-fg">{title}</h2>
      {children}
    </section>
  );
}

const receivableLabel = (item: DebtReceivable): string =>
  item.type === 'invoice' ? `Facture ${item.reference ?? ''}`.trim() : `Échéance du ${formatDateFr(item.dueDate)}`;

const receivableDetail = (item: DebtReceivable): string =>
  [item.rent && item.charges ? `Loyer ${moneyText(item.rent)} + provisions ${moneyText(item.charges)}` : null, plural(item.daysOverdue, 'jour', 'jours')]
    .filter((part) => part !== null)
    .join(' · ');

function Composition({ account }: { account: DebtorAccount }) {
  const items = account.leases.flatMap((lease) => lease.receivables);
  return (
    <Block id="account-debt" title="Composition de la dette">
      {items.length === 0 ? (
        <p className="text-body text-fg-subtle">Aucune somme échue.</p>
      ) : (
        <ul>
          {items.map((item) => (
            <li key={item.itemId} className="flex items-start justify-between gap-2 border-t border-line py-2 first:border-t-0">
              <span className="flex min-w-0 flex-col">
                <b className="text-body-strong text-fg">{receivableLabel(item)}</b>
                <span className="text-caption text-fg-subtle">{receivableDetail(item)}</span>
              </span>
              <span className="whitespace-nowrap text-body text-fg">{moneyText(item.outstanding)}</span>
            </li>
          ))}
          <li className="flex items-center justify-between gap-2 border-t border-line pt-2">
            <b className="text-body-strong text-fg">Total dû</b>
            <b className="whitespace-nowrap text-body-strong text-fg-danger">{moneyText(account.balanceDue)}</b>
          </li>
        </ul>
      )}
    </Block>
  );
}

function NextSteps({ account, writable, onRemind }: { account: DebtorAccount; writable: boolean; onRemind: (lease: DebtorLease) => void }) {
  const pending = account.leases.filter((lease) => lease.nextStep !== null);
  const action = (lease: DebtorLease) => {
    const reminder = lease.nextStep === 'first_reminder' || lease.nextStep === 'second_reminder';
    if (reminder && writable && lease.outstanding.amount > 0) {
      return (
        <Button variant="secondary" size="sm" aria-label={`Relancer, bail ${lease.leaseReference}`} onClick={() => { onRemind(lease); }}>Relancer</Button>
      );
    }
    return lease.case ? (
      <LinkButton href={recoveryPaths.case(lease.case.id)} size="sm">Voir le dossier</LinkButton>
    ) : (
      <LinkButton href={recoveryPaths.debt(account.partyId, lease.leaseId)} size="sm">Voir la fiche</LinkButton>
    );
  };
  return (
    <Block id="account-next" title="Prochaines étapes">
      {pending.length === 0 ? (
        <p className="text-body text-fg-subtle">Rien à faire pour le moment.</p>
      ) : (
        <ul>
          {pending.map((lease) => (
            <li key={lease.leaseId} className="flex flex-wrap items-center justify-between gap-2 border-t border-line py-2 first:border-t-0">
              <span className="flex min-w-0 flex-col">
                <b className="text-body-strong text-fg">{lease.nextStep === null ? '' : nextStepLabel[lease.nextStep]}</b>
                <span className="text-caption text-fg-subtle">{`Bail ${lease.leaseReference}${lease.reminders.lastOn ? ` · relancé le ${formatDateFr(lease.reminders.lastOn)}` : ''}`}</span>
              </span>
              {action(lease)}
            </li>
          ))}
        </ul>
      )}
    </Block>
  );
}

function Guarantees({ account }: { account: DebtorAccount }) {
  const current = account.leases.filter((lease) => lease.case?.status !== 'closed');
  const [main] = current;
  if (!main) return null;
  const deposit = { currency: main.depositHeld.currency, amount: current.reduce((sum, lease) => sum + lease.depositHeld.amount, 0) };
  const guarantors = current.every((lease) => lease.guarantors === null) ? null : current.flatMap((lease) => lease.guarantors ?? []);
  const insured = current.map((lease) => lease.insuredUntil).find((date) => date !== null) ?? null;
  return (
    <Block id="account-guarantees" title="Garanties">
      <DescriptionList
        termWidth="120px"
        items={[
          { term: 'Dépôt de garantie', detail: deposit.amount > 0 ? moneyText(deposit) : 'Aucun dépôt détenu' },
          ...(guarantors === null ? [] : [{ term: 'Garant', detail: guarantors.map((guarantor) => guarantor.name ?? 'Garant inconnu').join(', ') || 'Aucun' }]),
          { term: 'Assurance', detail: insured ? `valide jusqu’au ${formatDateFr(insured)}` : 'Aucune attestation en cours' },
        ]}
      />
    </Block>
  );
}

export function TenantAccountAside({ account, writable, onRemind }: { account: DebtorAccount; writable: boolean; onRemind: (lease: DebtorLease) => void }) {
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <Composition account={account} />
      <NextSteps account={account} writable={writable} onRemind={onRemind} />
      <Guarantees account={account} />
    </div>
  );
}
