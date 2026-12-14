'use client';

import { Avatar, Badge, Button, Icon } from '@eguardimmo/ui';
import { Mail, Send, Wallet } from 'lucide-react';
import { useState } from 'react';
import type { DebtorAccount } from '../../../finances/recovery/debtModel';
import { useRecoveryPermissions } from '../../../finances/recovery/hooks';
import { ReminderDialog } from '../../../finances/recovery/ReminderDialog';
import type { ReminderTarget } from '../../../finances/recovery/ReminderDialog';
import { useRentPermissions } from '../../../finances/rent/hooks';
import { rentPaths } from '../../../finances/rent/paths';
import { ActionMenu } from '../../kit/ActionMenu';
import { LinkButton, PageHeader } from '../../kit/PageHeader';
import { formatDateFr, todayIso } from '../../kit/dates';
import { links } from '../../kit/links';
import { useGestionNavigation } from '../../kit/navigation';
import { locatairesPaths } from '../../paths';
import type { TenantDetail } from '../api/schemas';
import { initialsFrom, situationOf, tenantKind } from '../format';
import { useTenantActions } from '../useTenantActions';

export const tenantLead = (tenant: TenantDetail) => <Avatar initials={initialsFrom(tenant.display_name)} size="lg" />;

function subtitleOf(tenant: TenantDetail): string {
  const { unit } = tenant;
  return [
    tenantKind[tenant.kind],
    tenant.since ? `Locataire depuis le ${formatDateFr(tenant.since)}` : null,
    unit ? `${unit.reference}, ${unit.address.line1}, ${unit.address.postal_code} ${unit.address.city}` : null,
  ]
    .filter((part) => part !== null)
    .join(' · ');
}

function remindersFor(tenant: TenantDetail, account: DebtorAccount | undefined): ReminderTarget[] {
  return (account?.leases ?? [])
    .filter((lease) => lease.outstanding.amount > 0)
    .map((lease) => ({
      leaseId: lease.leaseId,
      partyId: tenant.id,
      name: tenant.display_name,
      leaseReference: lease.leaseReference,
      hasAccount: lease.hasAccount,
      remindedToday: lease.reminders.lastOn === todayIso(),
    }));
}

export function DetailHeader({ tenant, account }: { tenant: TenantDetail; account: DebtorAccount | undefined }) {
  const navigation = useGestionNavigation();
  const canRemind = useRecoveryPermissions().write;
  const canRecordPayment = useRentPermissions().recordPayment;
  const { actionsFor, dialogs } = useTenantActions();
  const [targets, setTargets] = useState<ReminderTarget[] | null>(null);
  const reminders = remindersFor(tenant, account);
  const name = tenant.display_name;
  const situation = situationOf(tenant);
  const leases = tenant.leases.map((lease) => ({ id: lease.id, label: lease.unit?.reference ?? lease.reference }));

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Locataires', href: locatairesPaths.list }, { label: name }]}
        lead={tenantLead(tenant)}
        title={name}
        badges={
          <>
            <Badge tone={situation.tone}>{tenant.debt ? 'Loyer en retard' : situation.label}</Badge>
            {tenant.portal_active ? <Badge tone="success">Espace locataire actif</Badge> : null}
          </>
        }
        subtitle={subtitleOf(tenant)}
        actions={
          <>
            {navigation.writeToTenant ? (
              navigation.writeToTenant({ partyId: tenant.id, partyName: name, leases, ...(tenant.lease ? { defaultLeaseId: tenant.lease.id } : {}) })
            ) : (
              <LinkButton href={links.newMessage(tenant.id)} icon={Send}>
                Écrire
              </LinkButton>
            )}
            {canRemind && reminders.length > 0 ? (
              <Button variant="secondary" onClick={() => { setTargets(reminders); }}>
                <Icon icon={Mail} />
                Relancer
              </Button>
            ) : null}
            {canRecordPayment && tenant.lease ? (
              <LinkButton href={rentPaths.newPayment(tenant.lease.id)} variant="primary" icon={Wallet}>
                Enregistrer un paiement
              </LinkButton>
            ) : null}
            <ActionMenu label="Plus d’actions sur le locataire" items={actionsFor(tenant, { sheet: false, message: false })} />
          </>
        }
      />
      <ReminderDialog targets={targets} onClose={() => { setTargets(null); }} />
      {dialogs}
    </>
  );
}
