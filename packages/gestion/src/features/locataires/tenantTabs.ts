import type { ListTab } from './kit/useListView';
import type { Tenant } from './schemas';

export function tenantTabs({ portal, debt, inDebt }: { portal: boolean; debt: boolean; inDebt: (tenant: Tenant) => boolean }): ListTab<Tenant>[] {
  const tabs: (ListTab<Tenant> | false)[] = [
    { id: 'suivre', label: 'À suivre', match: (tenant) => tenant.status === 'actif' && (tenant.state === 'retard' || tenant.state === 'preavis') },
    { id: 'tous', label: 'Tous', match: (tenant) => tenant.status !== 'archive' },
    debt && { id: 'dette', label: 'En dette', match: (tenant) => tenant.status === 'actif' && inDebt(tenant) },
    { id: 'preavis', label: 'Préavis', match: (tenant) => tenant.status === 'actif' && tenant.state === 'preavis' },
    portal && { id: 'invitations', label: 'Invitations', match: (tenant) => tenant.status === 'invite' },
    { id: 'archives', label: 'Anciens locataires', match: (tenant) => tenant.status === 'archive' },
  ];
  return tabs.filter((tab) => tab !== false);
}
