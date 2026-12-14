'use client';

import {
  Button,
  ColumnsMenu,
  ConfirmDialog,
  EmptyState,
  FilterBar,
  Icon,
  IconButton,
  ListCard,
  ListFooter,
  ListTabs,
  PageHeader,
  SelectionBar,
  useSelection,
} from '@eguardimmo/ui';
import { SavedViews } from '@eguardimmo/shell';
import { Home, LayoutGrid, List, Plus, SearchX } from 'lucide-react';
import { useState } from 'react';
import { RowActions } from '../components/RowActions';
import { ErrorPanel, SkeletonRows } from '../components/QueryState';
import { useBiensEnvironment } from '../environment';
import { useCommand } from '../hooks/useCommand';
import { downloadFile } from '../lib/files';
import { plural } from '../lib/text';
import { biensPaths } from '../paths';
import type { PortfolioPage, PortfolioRow } from './api/schemas';
import { ArchivedLotsDialog } from './ArchivedLotsDialog';
import { DEFAULT_CRITERIA, PAGE_SIZES, fromSavedFilters, portfolioQuery, savedFilters } from './criteria';
import type { Criteria, PortfolioLayout, PortfolioSort, PortfolioView } from './criteria';
import { EXPORT_COLUMNS, portfolioCsv } from './exportCsv';
import { exactMoney } from './format';
import { useDebounced, usePortfolio } from './hooks';
import { PortfolioExport } from './PortfolioExport';
import { PortfolioSearchAndFilters, PortfolioTokens } from './PortfolioFilters';
import { PortfolioGallery } from './PortfolioGallery';
import { PortfolioKpis } from './PortfolioKpis';
import { COLUMNS, PortfolioTable } from './PortfolioTable';

const TABS: readonly { value: PortfolioView; label: string }[] = [
  { value: 'all', label: 'Tous' },
  { value: 'debt', label: 'En dette' },
  { value: 'notice', label: 'Préavis' },
  { value: 'vacant', label: 'Vacants' },
  { value: 'mandate_renewal', label: 'Mandat à renouveler' },
];

const DESCRIBED_SORTS: readonly PortfolioSort[] = ['rent', 'debt'];

function subtitleOf(kpis: PortfolioPage['kpis'] | undefined): string {
  if (!kpis) return 'Les lots que l’agence gère pour ses mandants.';
  const { total, under_mandate: managed, mandants } = kpis.units;
  const lots = managed === total ? plural(total, 'lot rattaché', 'lots rattachés') : `${plural(managed, 'lot')} sur ${String(total)} rattachés`;
  return `${lots} à ${plural(mandants, 'mandant')}. Cliquez sur une photo pour ouvrir la fiche du bien.`;
}

function rentTotal(rows: readonly PortfolioRow[]): string | null {
  const totals = rows.flatMap((row) => (row.rent ? [row.rent.total] : []));
  const [first] = totals;
  if (!first || totals.some((money) => money.currency !== first.currency)) return null;
  return `Loyers : ${exactMoney({ currency: first.currency, amount: totals.reduce((sum, money) => sum + money.amount, 0) })}`;
}

function LayoutToggle({ value, onChange }: { value: PortfolioLayout; onChange: (layout: PortfolioLayout) => void }) {
  return (
    <span role="group" aria-label="Affichage" className="inline-flex shrink-0 overflow-hidden rounded-md border border-line">
      {(
        [
          { id: 'list', label: 'Liste', icon: List },
          { id: 'gallery', label: 'Galerie de photos', icon: LayoutGrid },
        ] as const
      ).map((option) => (
        <IconButton
          key={option.id}
          size="md"
          label={option.label}
          icon={option.icon}
          aria-pressed={value === option.id}
          onClick={() => { onChange(option.id); }}
          className={value === option.id ? 'rounded-none! bg-action-subtle text-action-on-subtle!' : 'rounded-none!'}
        />
      ))}
    </span>
  );
}

export function AgencyPortfolioScreen() {
  const { Link } = useBiensEnvironment();
  const [criteria, setCriteria] = useState<Criteria>(DEFAULT_CRITERIA);
  const [layout, setLayout] = useState<PortfolioLayout>('list');
  const [columns, setColumns] = useState<string[]>(() => COLUMNS.map((column) => column.value));
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState<number>(PAGE_SIZES[0]);
  const [archiving, setArchiving] = useState<PortfolioRow[] | null>(null);
  const [archivedOpen, setArchivedOpen] = useState(false);
  const search = useDebounced(criteria.q);
  const query = usePortfolio(portfolioQuery({ ...criteria, q: search }, page, perPage));
  const data = query.data;
  const rows = data?.data ?? [];
  const selection = useSelection(rows.map((row) => row.unit.id));
  const chosen = rows.filter((row) => selection.isSelected(row.unit.id));

  const archive = useCommand((source, ids: string[]) => source.setLotsArchived(ids, true), {
    success: (_result, ids) => plural(ids.length, 'bien archivé', 'biens archivés'),
    onDone: () => {
      selection.clear();
      setArchiving(null);
    },
  });

  const change = (patch: Partial<Criteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
    selection.clear();
  };

  const sortBy = (sort: PortfolioSort) => {
    if (criteria.sort === sort) change({ direction: criteria.direction === 'asc' ? 'desc' : 'asc' });
    else change({ sort, direction: DESCRIBED_SORTS.includes(sort) ? 'desc' : 'asc' });
  };

  const total = data?.meta.total ?? 0;
  const first = total === 0 ? 0 : (page - 1) * perPage + 1;
  const last = total === 0 ? 0 : first + rows.length - 1;
  const emptyPortfolio = data?.kpis.units.total === 0;

  const content = () => {
    if (query.isError) return <div className="p-4"><ErrorPanel title="Les biens n’ont pas pu être chargés" onRetry={query.refetch} /></div>;
    if (!data) return <div className="p-4"><SkeletonRows rows={6} label="Chargement des biens" /></div>;
    if (rows.length === 0) {
      if (emptyPortfolio) {
        return (
          <EmptyState icon={Home} title="Aucun bien pour le moment" description="Ajoutez un premier lot pour suivre son mandat, son bail et ses loyers.">
            <Button asChild>
              <Link href={biensPaths.newLot}>Ajouter un bien</Link>
            </Button>
          </EmptyState>
        );
      }
      return (
        <EmptyState icon={SearchX} title="Aucun bien ne correspond" description="Modifiez la recherche ou retirez des filtres pour élargir la liste.">
          <Button variant="secondary" onClick={() => { change({ ...DEFAULT_CRITERIA }); }}>
            Réinitialiser les filtres
          </Button>
        </EmptyState>
      );
    }
    return layout === 'gallery' ? (
      <PortfolioGallery rows={rows} visible={columns} selection={selection} />
    ) : (
      <PortfolioTable rows={rows} visible={columns} criteria={criteria} onSort={sortBy} selection={selection} onArchive={(row) => { setArchiving([row]); }} />
    );
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Gestion' }, { label: 'Biens sous mandat' }]}
        title="Biens sous mandat"
        count={data?.kpis.units.total}
        subtitle={subtitleOf(data?.kpis)}
        actions={
          <>
            <PortfolioExport criteria={{ ...criteria, q: search }} total={total} pageRows={rows} />
            <Button asChild>
              <Link href={biensPaths.newLot}>
                <Icon icon={Plus} />
                Ajouter un bien
              </Link>
            </Button>
            <RowActions
              name="le parc"
              items={[
                { id: 'properties', label: 'Immeubles', href: biensPaths.immeubles },
                { id: 'new-property', label: 'Ajouter un immeuble', href: biensPaths.newImmeuble },
                { id: 'archived', label: 'Lots archivés', onSelect: () => { setArchivedOpen(true); } },
              ]}
            />
          </>
        }
      />
      {data ? <PortfolioKpis kpis={data.kpis} debtSelected={criteria.view === 'debt'} onShowDebts={() => { change({ view: criteria.view === 'debt' ? 'all' : 'debt' }); }} /> : null}
      <ListCard aria-label="Liste des biens">
        <ListTabs
          label="Vues des biens"
          value={criteria.view}
          onValueChange={(next) => { change({ view: TABS.find((tab) => tab.value === next)?.value ?? 'all' }); }}
          tabs={TABS.map((tab) => ({ ...tab, count: data?.counts[tab.value] }))}
          end={
            <SavedViews
              screen="biens"
              filters={savedFilters(criteria, layout)}
              onApply={(filters) => {
                const saved = fromSavedFilters(filters);
                setLayout(saved.layout);
                change(saved.criteria);
              }}
            />
          }
        >
          <FilterBar
            summary={data ? plural(total, 'bien') : null}
            end={
              <>
                <ColumnsMenu columns={COLUMNS.map((column) => ({ value: column.value, label: column.label, locked: column.locked ?? false }))} visible={columns} onChange={setColumns} />
                <LayoutToggle value={layout} onChange={setLayout} />
              </>
            }
          >
            <PortfolioSearchAndFilters criteria={criteria} facets={data?.facets} onChange={change} />
          </FilterBar>
          <PortfolioTokens criteria={criteria} facets={data?.facets} onChange={change} onClearAll={() => { change({ letting: '', unitType: '', city: '', mandant: '', tenant: '', debt: '', property: '' }); }} />
          <SelectionBar count={selection.selectedIds.length} summary={rentTotal(chosen)} onClear={selection.clear}>
            <Button variant="nav" size="sm" onClick={() => { downloadFile('biens-selection.csv', portfolioCsv(chosen, EXPORT_COLUMNS.map((column) => column.value))); }}>
              Exporter la sélection
            </Button>
            <Button variant="nav" size="sm" onClick={() => { setArchiving(chosen); }}>
              Archiver
            </Button>
          </SelectionBar>
          {content()}
          {data && rows.length > 0 ? (
            <ListFooter
              summary={`Affichage de ${String(first)} à ${String(last)} sur ${String(total)}`}
              pageSize={perPage}
              pageSizes={PAGE_SIZES}
              onPageSizeChange={(size) => { setPerPage(size); setPage(1); selection.clear(); }}
              page={page}
              hasPrevious={page > 1}
              hasNext={page < data.meta.last_page}
              onPrevious={() => { setPage(page - 1); selection.clear(); }}
              onNext={() => { setPage(page + 1); selection.clear(); }}
            />
          ) : null}
        </ListTabs>
      </ListCard>
      <ArchivedLotsDialog open={archivedOpen} onOpenChange={setArchivedOpen} />
      <ConfirmDialog
        open={archiving !== null}
        onOpenChange={(open) => { if (!open) setArchiving(null); }}
        title={archiving && archiving.length > 1 ? `Archiver ${plural(archiving.length, 'bien')} ?` : 'Archiver ce bien ?'}
        description={archiving ? `${archiving.map((row) => row.unit.reference).join(', ')} : retiré de la liste des biens. La restauration se fait depuis « Lots archivés ».` : ''}
        confirmLabel="Archiver"
        loading={archive.isPending}
        onConfirm={() => { if (archiving) archive.execute(archiving.map((row) => row.unit.id)); }}
      />
    </>
  );
}
