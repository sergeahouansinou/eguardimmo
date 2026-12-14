'use client';

import { SavedViews } from '@eguardimmo/shell';
import { Alert, Button, Card, EmptyState, ListCard, ListTabs, PageHeader, SegmentedControl, TextField } from '@eguardimmo/ui';
import { Percent } from 'lucide-react';
import { useState } from 'react';
import { z } from 'zod';
import { FeesTable } from './FeesTable';
import { dashMoney } from './overview/format';
import { FeesRowsTable, rateOfTerm, sourceText } from './overview/FeesRowsTable';
import type { FeeLine } from './overview/FeesRowsTable';
import { FeesKpis, FeesSideCards } from './overview/FeesSummary';
import { useFeesOverview } from './overview/hooks';
import { ListExport } from './overview/ListExport';
import type { ExportColumn } from './overview/ListExport';
import { currentMonth, lowerMonth, monthsBack } from './overview/months';
import { OwnerFundsGate } from './parts';
import { ownerFundsPaths } from './paths';
import { ListLoading, useGestionNavigation } from '../../locataires/kit';
import { monthLabel } from '../../locataires/kit/dates';

const PERIODS = ['current', 'previous', 'year'] as const;
const filtersSchema = z.object({ tab: z.enum(PERIODS).catch('current') });

const EXPORT_COLUMNS: ExportColumn<FeeLine>[] = [
  { value: 'mandant', label: 'Mandant', cell: (line) => line.mandant.display_name },
  { value: 'mandate', label: 'Mandat', cell: (line) => line.mandate.reference },
  { value: 'rate', label: 'Taux', cell: (line) => rateOfTerm(line.term) },
  { value: 'collected', label: 'Loyers encaissés', cell: (line) => dashMoney(line.collected) },
  { value: 'fees', label: 'Honoraires TTC', cell: (line) => dashMoney(line.fees) },
  { value: 'uncollected', label: 'À prélever après encaissement', cell: (line) => dashMoney(line.fees_on_uncollected) },
  { value: 'state', label: 'État', cell: sourceText },
];

export function FeesPage() {
  return (
    <OwnerFundsGate>
      <FeesContent />
    </OwnerFundsGate>
  );
}

function FeesContent() {
  const { Link } = useGestionNavigation();
  const [filters, setFilters] = useState<z.infer<typeof filtersSchema>>({ tab: 'current' });
  const year = currentMonth().slice(0, 4);
  const month = filters.tab === 'previous' ? monthsBack(1) : currentMonth();
  const overview = useFeesOverview(filters.tab === 'year' ? { year } : { month });
  const rows = overview.data?.rows ?? [];
  const periodName = filters.tab === 'year' ? year : lowerMonth(month);
  const periodLabel = filters.tab === 'year' ? `de ${year}` : /^[aeiouyéè]/i.test(periodName) ? `d’${periodName}` : `de ${periodName}`;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Finances' }, { label: 'Honoraires' }]}
        title="Honoraires"
        subtitle="Honoraires de gestion retenus sur les loyers encaissés, selon le barème de chaque mandat."
        actions={
          <>
            <ListExport title="Exporter les honoraires" filename={`honoraires-${filters.tab === 'year' ? year : month}.csv`} rows={rows} columns={EXPORT_COLUMNS} idOf={(line) => line.mandate.id} />
            <Button asChild>
              <Link href={ownerFundsPaths.simulation}>Modifier le barème</Link>
            </Button>
          </>
        }
      />
      {overview.data ? <FeesKpis overview={overview.data} period={periodLabel} /> : null}
      <ListCard aria-label="Honoraires par mandant">
        <ListTabs
          label="Périodes des honoraires"
          value={filters.tab}
          onValueChange={(tab) => { setFilters(filtersSchema.parse({ tab })); }}
          tabs={[
            { value: 'current', label: monthLabel(currentMonth()) },
            { value: 'previous', label: monthLabel(monthsBack(1)) },
            { value: 'year', label: `Année ${year}` },
          ]}
          end={<SavedViews screen="honoraires" filters={filters} onApply={(saved) => { setFilters(filtersSchema.parse(saved)); }} />}
        >
          {overview.isError ? <div className="p-4"><Alert tone="warning" title="Vue par mandat indisponible">{`${overview.error?.message ?? 'La vue n’a pas pu être chargée.'} Les relevés restent disponibles ci-dessous.`}</Alert></div> : null}
          {!overview.data && !overview.isError ? <div className="p-4"><ListLoading label="Chargement des honoraires par mandant" /></div> : null}
          {overview.data && rows.length === 0 ? (
            <div className="p-4"><EmptyState icon={Percent} title="Aucun mandat sur cette période" description="Les mandats en gestion apparaissent ici avec leurs honoraires." /></div>
          ) : null}
          {overview.data && rows.length > 0 ? <FeesRowsTable overview={overview.data} /> : null}
        </ListTabs>
      </ListCard>
      {overview.data ? <FeesSideCards overview={overview.data} month={periodName} /> : null}
      <Statements />
    </>
  );
}

function Statements() {
  const [month, setMonth] = useState('');
  const valid = /^\d{4}-(0[1-9]|1[0-2])$/.test(month);
  const current = currentMonth();
  const previous = monthsBack(1);
  const periods = [
    { value: '', label: 'Tous les mois' },
    { value: current, label: monthLabel(current) },
    { value: previous, label: monthLabel(previous) },
  ];

  return (
    <>
      <Alert tone="info" title="Aucune saisie ni aucun calcul dans cet écran">
        Le relevé d’un mois est figé à la première validation de lot qui le requiert ; la facture d’honoraires est émise par le serveur au mandant et réglée par compensation sur son compte. Le barème (base, minimum, mode TTC ou HT) est porté par le mandat.
      </Alert>
      <Card role="region" aria-label="Relevés d’honoraires" className="gap-3">
        <h2 className="text-block-title text-fg">Relevés d’honoraires</h2>
        <SegmentedControl label="Période" options={periods} value={month} onValueChange={setMonth} />
        <div className="grid grid-cols-1 items-end gap-2 sm:grid-cols-2 lg:grid-cols-4">
          <TextField label="Mois" type="month" placeholder="AAAA-MM" value={month} onChange={(event) => { setMonth(event.target.value); }} hint="Laissez vide pour tous les mois." />
        </div>
        <FeesTable key={valid ? month : 'tous'} month={valid ? month : undefined} />
      </Card>
    </>
  );
}
