import { cx } from '@eguardimmo/ui';
import { TenantAvatar, TenantStateBadge, tenantKindLabel } from './TenantParts';
import { ActionMenu, LinkButton, useGestionNavigation } from './kit';
import type { ActionItem } from './kit';
import { links } from './kit/links';
import { locatairesPaths } from './paths';
import { tenantNameOf, unitFullLabel } from './schemas';
import type { Tenant, Unit } from './schemas';

export function TenantRow({ tenant, unit, actions, card, grid, amount }: { tenant: Tenant; unit: Unit | undefined; actions: ActionItem[]; card: boolean; grid: string; amount: { text: string; due: boolean } | null }) {
  const { Link } = useGestionNavigation();
  const name = tenantNameOf(tenant);
  const late = tenant.state === 'retard';
  return (
    <li
      className={cx(
        'min-w-0',
        card
          ? 'flex flex-col gap-2 rounded-lg border border-line p-3'
          : 'grid grid-cols-[minmax(0,1fr)_auto] items-center gap-x-3 gap-y-1 border-t border-line py-2 first:border-t-0',
        !card && grid,
      )}
    >
      <div className="flex min-w-0 items-center gap-2.5">
        <TenantAvatar tenant={tenant} />
        <div className="flex min-w-0 flex-col">
          <Link href={locatairesPaths.detail(tenant.id)} className="truncate text-body-strong text-fg hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus">
            {name}
          </Link>
          <span className="truncate text-caption text-fg-subtle">{`${tenantKindLabel(tenant.kind)} · ${tenant.phone || 'Téléphone non renseigné'} · ${tenant.email}`}</span>
        </div>
      </div>
      <span className={cx('truncate text-caption text-fg-muted', !card && 'order-3 col-span-2 md:order-none md:col-span-1')}>
        {unit ? unitFullLabel(unit) : 'Aucun logement'}
      </span>
      {amount ? <span className={cx('text-body-strong tabular-nums md:text-right', amount.due ? 'text-fg-danger' : 'text-fg')}>{amount.text}</span> : null}
      <span className="justify-self-start"><TenantStateBadge state={tenant.state} /></span>
      <span className="flex items-center justify-end gap-1.5">
        {late ? (
          <LinkButton href={links.newCourrier({ modele: 'relance-de-loyer-impaye', locataire: tenant.id })} variant="primary" size="sm">Relancer</LinkButton>
        ) : (
          <LinkButton href={locatairesPaths.detail(tenant.id)} variant="ghost" size="sm">Ouvrir</LinkButton>
        )}
        <ActionMenu label={`Plus d’actions, ${name}`} items={actions} />
      </span>
    </li>
  );
}
