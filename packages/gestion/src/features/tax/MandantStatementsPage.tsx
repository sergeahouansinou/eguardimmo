'use client';

import { Button, Card, EmptyState, Icon, Select } from '@eguardimmo/ui';
import { FilePlus2, Receipt } from 'lucide-react';
import { useState } from 'react';
import { CursorPager, useCursorPages } from '../finances/rent/CursorPager';
import { LinkButton, PageHeader } from '../locataires/kit';
import { links } from '../locataires/kit/links';
import { QueryState } from '../orgapi/QueryState';
import { useOrgPermission } from '../orgapi/hooks';
import { GenerateDialog } from './GenerateDialog';
import { SummariesTable } from './SummariesTable';
import { useStatements, useTaxMandants, useTaxRetry } from './hooks';
import { SUPPORTED_YEAR } from './model';
import { taxPaths } from './paths';

const ALL = 'all';
const YEARS_SHOWN = 5;
const yearOptions = [{ value: ALL, label: 'Tous les exercices' }, ...Array.from({ length: YEARS_SHOWN }, (_, index) => String(SUPPORTED_YEAR - index)).map((year) => ({ value: year, label: `Revenus ${year}` }))];

export function MandantStatementsPage() {
  const [mandantId, setMandantId] = useState<string | null>(null);
  const [incomeYear, setIncomeYear] = useState<number | null>(null);
  const [generating, setGenerating] = useState(false);
  const pages = useCursorPages();
  const retry = useTaxRetry();
  const statements = useStatements({ incomeYear, mandantId, cursor: pages.cursor });
  const mandants = useTaxMandants();
  const prepare = useOrgPermission('tax_prepare');
  const names = new Map((mandants.data ?? []).map((mandant) => [mandant.partyId, mandant.name]));

  return (
    <>
      <PageHeader
        crumbs={[{ label: 'Accueil', href: links.home }, { label: 'Finances', href: '/finances' }, { label: 'Fiscalité' }]}
        title="Fiscalité des mandants"
        subtitle={`Revenus fonciers ${String(SUPPORTED_YEAR)} par mandant, prêts à reporter sur la déclaration. À générer, vérifier puis publier dans l’espace du mandant.`}
        actions={
          <>
            <LinkButton href={taxPaths.home}>Vue par mandant</LinkButton>
            {prepare.write ? (
              <Button onClick={() => { setGenerating(true); }}>
                <Icon icon={FilePlus2} />
                Générer les relevés
              </Button>
            ) : null}
          </>
        }
      />
      <div className="grid grid-cols-1 gap-2 sm:grid-cols-2 lg:grid-cols-3">
        <Select
          label="Mandant"
          placeholder="Tous les mandants"
          searchable
          value={mandantId ?? ALL}
          onValueChange={(value) => { setMandantId(value === ALL ? null : value); pages.reset(); }}
          options={[{ value: ALL, label: 'Tous les mandants' }, ...(mandants.data ?? []).map((mandant) => ({ value: mandant.partyId, label: mandant.name }))]}
        />
        <Select
          label="Exercice"
          placeholder="Tous les exercices"
          value={incomeYear === null ? ALL : String(incomeYear)}
          onValueChange={(value) => { setIncomeYear(value === ALL ? null : Number(value)); pages.reset(); }}
          options={yearOptions}
        />
      </div>
      <QueryState query={statements} label="Chargement des relevés" title="Impossible de charger les relevés" onRetry={retry} />
      {statements.data === undefined ? null : statements.data.items.length === 0 && pages.page === 1 ? (
        <EmptyState icon={Receipt} title={mandantId === null && incomeYear === null ? 'Aucun relevé généré' : 'Aucun relevé pour ces filtres'} description="Générez les relevés de l’année pour vos mandants : chacun est calculé par le serveur à partir de ses encaissements et de ses dépenses.">
          {prepare.write && mandantId === null && incomeYear === null ? <Button onClick={() => { setGenerating(true); }}>Générer les relevés</Button> : null}
        </EmptyState>
      ) : (
        <Card role="region" aria-label="Relevés fiscaux" className="gap-2">
          <SummariesTable items={statements.data.items} mandantNames={names} />
          <CursorPager pages={pages} nextCursor={statements.data.nextCursor} label="Pagination des relevés" />
        </Card>
      )}
      <GenerateDialog open={generating} mandants={mandants.data ?? []} loading={mandants.isPending} onClose={() => { setGenerating(false); }} />
    </>
  );
}
