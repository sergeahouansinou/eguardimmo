'use client';

import { KpiCard, KpiGrid } from '@eguardimmo/ui';
import { CircleAlert, CircleCheck, ShieldAlert, Users } from 'lucide-react';
import { plural } from '../../finances/recovery/debtLabels';
import type { TenantPage } from './api/schemas';
import type { TenantView } from './criteria';
import { days, exactMoney } from './format';

export function TenantsKpis({ kpis, view, onView }: { kpis: TenantPage['kpis']; view: TenantView; onView: (view: TenantView) => void }) {
  const { tenants, debt, punctuality } = kpis;
  const toggle = (next: TenantView) => { onView(view === next ? 'all' : next); };
  return (
    <section aria-label="Synthèse des locataires">
      <KpiGrid>
        <KpiCard
          label="Locataires"
          icon={Users}
          value={tenants.total}
          detail={`${plural(tenants.leases, 'bail en cours', 'baux en cours')}, ${plural(tenants.notice, 'préavis', 'préavis')}`}
        />
        <KpiCard
          label="Dettes en cours"
          icon={CircleAlert}
          tone={debt.tenants > 0 ? 'danger' : 'default'}
          value={exactMoney(debt.amount)}
          detail={debt.oldest_days === null ? 'Aucun impayé' : `${plural(debt.tenants, 'locataire', 'locataires')}, la plus ancienne : ${days(debt.oldest_days)}`}
          action="Localiser les dettes"
          selected={view === 'debt'}
          onSelect={() => { toggle('debt'); }}
        />
        <KpiCard
          label="Paiements à l’heure"
          icon={CircleCheck}
          value={punctuality.percent === null ? '—' : `${String(punctuality.percent)} %`}
          detail={punctuality.percent === null ? 'Aucune échéance sur la période' : 'sur les 3 derniers mois'}
        />
        <KpiCard
          label="Sans attestation d’assurance"
          icon={ShieldAlert}
          value={kpis.without_insurance}
          detail="attestation absente ou expirée"
          action="Réclamer"
          selected={view === 'without_insurance'}
          onSelect={() => { toggle('without_insurance'); }}
        />
      </KpiGrid>
    </section>
  );
}
