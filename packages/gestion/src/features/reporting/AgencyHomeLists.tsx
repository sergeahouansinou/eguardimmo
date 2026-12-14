'use client';

import { Button } from '@eguardimmo/ui';
import { CircleAlert, Handshake } from 'lucide-react';
import { TOP_DEBTS } from './AgencyHomeKpis';
import { useRenewals, useReportingPermissions } from './hooks';
import { moneyText, plural } from './labels';
import { reportingPaths } from './paths';
import { CardState } from './parts';
import { useDebts } from '../finances/recovery/hooks';
import { recoveryPaths } from '../finances/recovery/paths';
import { ItemRow, NoRows, SectionCard, useGestionNavigation } from '../locataires/kit';
import { formatDateFr } from '../locataires/kit/dates';

export function RenewalsPanel() {
  const { Link } = useGestionNavigation();
  const { createMandate } = useReportingPermissions();
  const renewals = useRenewals();
  const action = createMandate ? 'Renouveler' : 'Voir';
  return (
    <SectionCard
      id="accueil-mandats-a-renouveler"
      title="Mandats à renouveler"
      aside={renewals.data ? <Button variant="link" asChild><Link href={`${reportingPaths.mandates}?etat=a_renouveler`}>{`Tout voir, ${String(renewals.data.total)}`}</Link></Button> : undefined}
    >
      <CardState query={renewals} loading="Chargement des mandats à renouveler" failure="Les mandats à renouveler n’ont pas pu être chargés">
        {renewals.data && renewals.data.items.length > 0 ? (
          <ul>
            {renewals.data.items.map((mandate) => (
              <ItemRow
                key={mandate.id}
                icon={Handshake}
                tone="warning"
                title={`${mandate.mandantName}, mandat ${mandate.reference}`}
                detail={`${mandate.endsOn === null ? 'Sans échéance' : `Expire le ${formatDateFr(mandate.endsOn)}`} · ${plural(mandate.unitCount, 'lot', 'lots')}`}
                trailing={
                  <Button variant="link" asChild>
                    <Link href={reportingPaths.mandate(mandate.id)} aria-label={`${action} le mandat ${mandate.reference}`}>{action}</Link>
                  </Button>
                }
              />
            ))}
          </ul>
        ) : (
          <NoRows>Aucun mandat n’arrive à échéance.</NoRows>
        )}
      </CardState>
    </SectionCard>
  );
}

export function ArrearsByMandantPanel() {
  const { Link } = useGestionNavigation();
  const debts = useDebts(TOP_DEBTS);
  return (
    <SectionCard
      id="accueil-impayes"
      title="Impayés par mandant"
      aside={debts.data ? <Button variant="link" asChild><Link href={reportingPaths.arrears}>{`Tout voir, ${String(debts.data.summary.debts)}`}</Link></Button> : undefined}
    >
      <CardState query={debts} loading="Chargement des impayés" failure="Les impayés n’ont pas pu être chargés">
        {debts.data && debts.data.rows.length > 0 ? (
          <ul>
            {debts.data.rows.map((debt) => (
              <ItemRow
                key={`${debt.partyId}-${debt.leaseId}`}
                icon={CircleAlert}
                tone="danger"
                title={
                  <Link href={recoveryPaths.debt(debt.partyId, debt.leaseId)} className="hover:underline">
                    {[debt.mandant?.name ?? 'Sans mandant', debt.unit?.reference ?? debt.leaseReference].join(', ')}
                  </Link>
                }
                detail={[debt.partyName ?? 'Locataire', debt.daysOverdue === null ? null : plural(debt.daysOverdue, 'jour', 'jours')].filter(Boolean).join(' · ')}
                trailing={<span className="shrink-0 text-body-strong tabular-nums text-fg-danger">{moneyText(debt.outstanding)}</span>}
              />
            ))}
          </ul>
        ) : (
          <NoRows>Aucun impayé en cours.</NoRows>
        )}
      </CardState>
    </SectionCard>
  );
}
