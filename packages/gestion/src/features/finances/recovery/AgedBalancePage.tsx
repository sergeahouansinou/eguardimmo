'use client';

import { Button, Card, EmptyState, Icon, SegmentedControl } from '@eguardimmo/ui';
import { Download, Hourglass, Printer, Send } from 'lucide-react';
import { useState } from 'react';
import { AgedBalanceFilters } from './AgedBalanceFilters';
import { AgedBalanceKpis, BUCKET_SHORT } from './AgedBalanceKpis';
import { AgedBalanceTable } from './AgedBalanceTable';
import { GROUP_OPTIONS, NO_FILTERS, filterBalance, groupRows, mandantChoices, minimumOf, propertyChoices } from './agedBalanceView';
import type { GroupBy } from './agedBalanceView';
import { useAgedBalance } from './hooks';
import { actLabel, caseBadge } from './labels';
import { AGING_BUCKETS } from './model';
import type { AgedBalance } from './model';
import { recoveryPaths } from './paths';
import { PrintSheet } from './PrintSheet';
import { moneyText } from '../rent/labels';
import { ListLoading, LinkButton, LoadError, NoRows, PageHeader, useNotify } from '../../locataires/kit';
import { downloadCsv, toCsv } from '../../locataires/kit/csv';
import { formatDateFr } from '../../locataires/kit/dates';
import { links } from '../../locataires/kit/links';

const isGroupBy = (value: string): value is GroupBy => GROUP_OPTIONS.some((option) => option.value === value);

export function AgedBalancePage() {
  const balance = useAgedBalance();
  const notify = useNotify();
  const [by, setBy] = useState<GroupBy>('tenant');
  const [filters, setFilters] = useState(NO_FILTERS);

  const data = balance.data;
  const rows = data ? filterBalance(data.rows, filters) : [];

  const exportCsv = (source: AgedBalance) => {
    const lines = rows.map((row) => [
      row.name ?? 'Locataire inconnu',
      row.leaseReference,
      row.unit?.reference ?? '',
      row.unit?.propertyName ?? '',
      row.mandant?.name ?? '',
      moneyText(row.outstanding),
      ...AGING_BUCKETS.map((bucket) => moneyText(row.buckets[bucket])),
      formatDateFr(row.lastPaymentOn),
      row.followUp ? `${row.followUp.number} · ${caseBadge[row.followUp.status].label}${row.followUp.lastAct ? ` · ${actLabel[row.followUp.lastAct.type]}` : ''}` : '',
    ]);
    const headers = ['Locataire', 'Bail', 'Lot', 'Immeuble', 'Mandant', 'Dette totale', ...AGING_BUCKETS.map((bucket) => BUCKET_SHORT[bucket]), 'Dernier paiement', 'Suivi'];
    downloadCsv(`balance-agee-${source.asOf}.csv`, toCsv(headers, lines));
    notify({ title: 'Export prêt', description: `${String(lines.length)} ligne${lines.length > 1 ? 's' : ''} dans balance-agee-${source.asOf}.csv.` });
  };

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, { label: 'Finances' }, { label: 'Impayés', href: recoveryPaths.unpaid }, { label: 'Balance âgée' }]}
        title="Balance âgée des locataires"
        subtitle={data ? `La dette de chaque locataire répartie par ancienneté, au ${formatDateFr(data.asOf)}. Regroupez par mandant ou par immeuble pour le compte rendu.` : 'La dette de chaque locataire répartie par ancienneté.'}
        actions={
          <>
            <Button variant="secondary" disabled={!data || rows.length === 0} onClick={() => { if (data) exportCsv(data); }}>
              <Icon icon={Download} />
              Exporter la balance
            </Button>
            <Button variant="secondary" disabled={!data} onClick={() => { window.print(); }}>
              <Icon icon={Printer} />
              Imprimer
            </Button>
            <LinkButton href={recoveryPaths.unpaid} variant="primary" icon={Send}>
              Relancer les débiteurs
            </LinkButton>
          </>
        }
      />
      {balance.isError ? <LoadError title={balance.error?.message ?? 'La balance âgée n’a pas pu être chargée'} /> : null}
      {!balance.isError && !data ? <ListLoading label="Chargement de la balance âgée" /> : null}
      {data ? (
        <PrintSheet title={`Balance âgée des locataires, situation arrêtée le ${formatDateFr(data.asOf)}`}>
          <AgedBalanceKpis balance={data} />
          {data.rows.length === 0 ? (
            <EmptyState icon={Hourglass} title="Aucune dette échue" description="Tous les locataires sont à jour à cette date." />
          ) : (
            <Card role="region" aria-label="Balance âgée" className="gap-3">
              <div className="print:hidden">
                <SegmentedControl label="Regrouper la balance" options={GROUP_OPTIONS} value={by} onValueChange={(value) => { if (isGroupBy(value)) setBy(value); }} />
              </div>
              <AgedBalanceFilters asOf={data.asOf} filters={filters} minimumInvalid={minimumOf(data.rows, filters).kind === 'invalid'} mandants={mandantChoices(data.rows)} properties={propertyChoices(data.rows)} onChange={setFilters} />
              {rows.length === 0 ? <NoRows>{filters.term.trim() === '' ? 'Aucune ligne ne correspond aux filtres.' : `Aucune ligne ne correspond à « ${filters.term.trim()} ».`}</NoRows> : <AgedBalanceTable groups={groupRows(rows, by)} by={by} rows={rows} />}
              {data.unassigned.items > 0 ? (
                <p className="text-caption text-fg-subtle">{`${String(data.unassigned.items)} créance${data.unassigned.items > 1 ? 's' : ''} sans locataire rattaché, pour ${moneyText(data.unassigned.outstanding)}, hors de ce tableau.`}</p>
              ) : null}
            </Card>
          )}
        </PrintSheet>
      ) : null}
    </>
  );
}
