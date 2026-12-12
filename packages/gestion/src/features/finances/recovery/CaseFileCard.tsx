'use client';

import { Badge, Card, CardContent, CardHeader, CardTitle } from '@eguardimmo/ui';
import { caseBadge } from './labels';
import type { RecoveryCase } from './model';
import { DescriptionList, useGestionNavigation } from '../../locataires/kit';
import { formatDateFr } from '../../locataires/kit/dates';
import { locatairesPaths } from '../../locataires/paths';

export function CaseFileCard({ recoveryCase }: { recoveryCase: RecoveryCase }) {
  const { Link } = useGestionNavigation();
  const badge = caseBadge[recoveryCase.status];
  const items = [
    {
      term: 'Locataire',
      detail: <Link href={locatairesPaths.detail(recoveryCase.debtorId)} className="hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus">{recoveryCase.debtorName ?? 'Locataire inconnu'}</Link>,
    },
    { term: 'Bail', detail: recoveryCase.leaseReference ?? '—' },
    { term: 'Statut', detail: <Badge tone={badge.tone}>{badge.label}</Badge> },
    ...(recoveryCase.closedOn ? [{ term: 'Clos le', detail: formatDateFr(recoveryCase.closedOn) }] : []),
    ...(recoveryCase.statusReason ? [{ term: 'Motif', detail: recoveryCase.statusReason }] : []),
  ];
  return (
    <Card role="region" aria-label="Dossier" className="gap-3">
      <CardHeader>
        <CardTitle as="h2">Dossier</CardTitle>
      </CardHeader>
      <CardContent>
        <DescriptionList items={items} />
      </CardContent>
    </Card>
  );
}
