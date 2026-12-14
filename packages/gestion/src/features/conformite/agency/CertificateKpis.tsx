'use client';

import { KpiCard, KpiGrid } from '@eguardimmo/ui';
import { BadgeCheck, CalendarClock, FileCheck, RefreshCw } from 'lucide-react';
import { plural } from '../../finances/recovery/debtLabels';
import { formatDateFr } from '../../locataires/kit/dates';
import type { CertificateSummary } from '../model';

function renewalDetail(summary: CertificateSummary): string | undefined {
  if (summary.expired > 0) return `dont ${plural(summary.expired, 'expirée', 'expirées')}`;
  return summary.alerts[0]?.type.label;
}

export function CertificateKpis({ summary }: { summary: CertificateSummary }) {
  const missing = summary.total - summary.withFile;
  const next = summary.nextExpiry;
  return (
    <KpiGrid>
      <KpiCard label="Pièces suivies" icon={FileCheck} value={summary.total} detail={summary.total === 0 ? undefined : missing === 0 ? 'toutes déposées' : `${String(missing)} sans justificatif`} />
      <KpiCard label="Valides" icon={BadgeCheck} value={summary.valid} detail={summary.professionalCardValid ? 'dont la carte professionnelle' : undefined} />
      <KpiCard label="À renouveler" icon={RefreshCw} tone={summary.toRenew + summary.expired > 0 ? 'danger' : 'default'} value={summary.toRenew + summary.expired} detail={renewalDetail(summary)} />
      <KpiCard
        label="Prochaine échéance"
        icon={CalendarClock}
        value={next?.certificate.expiresOn ? formatDateFr(next.certificate.expiresOn) : '—'}
        detail={next ? `dans ${plural(next.days, 'jour', 'jours')}` : undefined}
      />
    </KpiGrid>
  );
}
