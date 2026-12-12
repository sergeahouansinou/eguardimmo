'use client';

import { Badge, Button, Card, CardHeader, CardTitle, Icon, StatCard, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import { CircleAlert, Clock, Download } from 'lucide-react';
import { useDebtors } from './hooks';
import { ageTone, daysLabel } from './labels';
import type { AgeBucket, DebtorsSummary } from './model';
import { moneyText } from '../rent/labels';
import { LoadError, useGestionNavigation, useNotify } from '../../locataires/kit';
import { downloadCsv, toCsv } from '../../locataires/kit/csv';
import { formatDateFr } from '../../locataires/kit/dates';
import { locatairesPaths } from '../../locataires/paths';

const BUCKET_LABEL: Record<AgeBucket, string> = { '0_30': '0 à 30 jours', '31_90': '31 à 90 jours', over_90: 'Plus de 90 jours' };

const plural = (count: number, one: string, many: string): string => `${String(count)} ${count > 1 ? many : one}`;
const itemsLabel = (count: number): string => (count === 0 ? 'aucune créance' : plural(count, 'créance', 'créances'));

export function DebtorsOverview() {
  const debtors = useDebtors();
  if (debtors.isError) return <LoadError title={debtors.error?.message ?? 'Les dettes par locataire n’ont pas pu être chargées'} />;
  if (!debtors.data) return null;
  return (
    <>
      <DebtKpis summary={debtors.data} />
      <DebtorsCard summary={debtors.data} />
    </>
  );
}

function DebtKpis({ summary }: { summary: DebtorsSummary }) {
  const count = summary.debtors.length;
  return (
    <section aria-label="Dette par ancienneté" className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
      <StatCard compact label="Dette totale" icon={CircleAlert} tone={summary.total.amount > 0 ? 'danger' : 'default'} value={moneyText(summary.total)}>
        {count === 0 ? 'aucun locataire' : plural(count, 'locataire', 'locataires')}
      </StatCard>
      {summary.buckets.map((bucket) => (
        <StatCard compact key={bucket.bucket} label={BUCKET_LABEL[bucket.bucket]} icon={Clock} value={moneyText(bucket.outstanding)}>
          {itemsLabel(bucket.items)}
        </StatCard>
      ))}
    </section>
  );
}

function DebtorsCard({ summary }: { summary: DebtorsSummary }) {
  const { Link } = useGestionNavigation();
  const notify = useNotify();
  if (summary.debtors.length === 0) return null;

  const exportCsv = () => {
    const rows = summary.debtors.map((debtor) => [debtor.name ?? 'Locataire inconnu', String(debtor.items), formatDateFr(debtor.oldestDueDate), String(debtor.daysOverdue), moneyText(debtor.outstanding)]);
    downloadCsv('dettes-locataires.csv', toCsv(['Locataire', 'Créances', 'Plus ancienne échéance', 'Retard (jours)', 'Reste dû'], rows));
    notify({ title: 'Export prêt', description: `${plural(rows.length, 'locataire exporté', 'locataires exportés')} dans dettes-locataires.csv.` });
  };

  return (
    <Card role="region" aria-label="Dettes par locataire" className="gap-3">
      <CardHeader className="flex flex-wrap items-center justify-between gap-2">
        <CardTitle as="h2">Dettes par locataire</CardTitle>
        <Button variant="secondary" size="sm" onClick={exportCsv}>
          <Icon icon={Download} />
          Exporter
        </Button>
      </CardHeader>
      <Table aria-label="Dette échue de chaque locataire">
        <TableHead>
          <TableRow>
            <TableHeaderCell>Locataire</TableHeaderCell>
            <TableHeaderCell numeric>Créances</TableHeaderCell>
            <TableHeaderCell>Plus ancienne échéance</TableHeaderCell>
            <TableHeaderCell>Retard</TableHeaderCell>
            <TableHeaderCell numeric>Reste dû</TableHeaderCell>
          </TableRow>
        </TableHead>
        <TableBody>
          {summary.debtors.map((debtor) => (
            <TableRow key={debtor.partyId}>
              <TableCell strong>
                <Link href={locatairesPaths.detail(debtor.partyId)} className="hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus">
                  {debtor.name ?? 'Locataire inconnu'}
                </Link>
              </TableCell>
              <TableCell numeric>{String(debtor.items)}</TableCell>
              <TableCell>{formatDateFr(debtor.oldestDueDate)}</TableCell>
              <TableCell><Badge tone={ageTone(debtor.daysOverdue)}>{daysLabel(debtor.daysOverdue)}</Badge></TableCell>
              <TableCell numeric className="text-fg-danger">{moneyText(debtor.outstanding)}</TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
      {summary.unassigned.items > 0 ? (
        <p className="text-caption text-fg-subtle">{`${itemsLabel(summary.unassigned.items)} sans locataire rattaché, pour ${moneyText(summary.unassigned.outstanding)}.`}</p>
      ) : null}
    </Card>
  );
}
