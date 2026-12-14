"use client";

import { PaiementsLoyerPage, ReasonDialog, bankingPaths, bankingPermissions, errorMessage, rentPaths, useCancelPayment, useGestionNavigation, useNotify, useRentPermissions } from "@eguardimmo/gestion";
import { SavedViews } from "@eguardimmo/shell";
import { Button, ColumnsMenu, EmptyState, ExportButton, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar, useSelection } from "@eguardimmo/ui";
import { Coins, GitCompare, Landmark, Percent, Plus, Upload, Wallet } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { RowMenu } from "@/components/ui/RowMenu";
import { agenceRoutes } from "@/espace/routes";
import { localToday, useDebounced } from "@/features/portefeuille/api/listState";
import { plural } from "@/features/portefeuille/labels";
import { downloadCsv, toCsv } from "@/lib/csv";
import { formatDay, monthName, ofMonth } from "@/lib/dates";
import { AmountFilter, amountRangeText } from "../AmountFilter";
import { OverviewState } from "../parts";
import { ENDPOINTS, fetchOverview, useFinanceSession, useOverview } from "../queries";
import type { CollectionRow, Collections } from "../schemas";
import { amount, cash, collectPages, monthLabel, pageSummary } from "../shared";
import { DEFAULT_COLLECTION_COLUMNS, EncaissementsApiTable, COLLECTION_COLUMNS } from "./EncaissementsApiTable";
import { COLLECTION_SEARCH_FIELDS, COLLECTION_TABS, METHOD_LABELS, collectionQuery, isMethod, periodOf, readCollectionFilters } from "./filters";
import type { CollectionFilters } from "./filters";
import { fullMonth } from "./period";
import { PeriodFilter } from "./PeriodFilter";
import { COLLECTION_CSV_HEADER, collectionCsvRow, payerName, reconcileText } from "./view";

const BREADCRUMB = [{ label: "Finances" }, { label: "Encaissements" }];
const TAB_LABELS = { received: "Reçus", to_reconcile: "À rapprocher", rejected: "Rejetés" };
const FEE_SOURCES = { statement: "relevés posés", estimate: "estimation au barème", mixed: "relevés et estimation" };

export function EncaissementsApiPage() {
  const { search } = useGestionNavigation();
  return search.get("bail") === null ? <EncaissementsContent /> : <PaiementsLoyerPage />;
}

function EncaissementsContent() {
  const todayIso = localToday();
  const { push } = useGestionNavigation();
  const notify = useNotify();
  const permissions = useRentPermissions();
  const cancel = useCancelPayment();
  const { client, organizationId, role } = useFinanceSession();
  const banking = bankingPermissions(role).available;
  const [filters, setFilters] = useState<CollectionFilters>(() => readCollectionFilters({}));
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(DEFAULT_COLLECTION_COLUMNS);
  const [exporting, setExporting] = useState(false);
  const [cancelling, setCancelling] = useState<CollectionRow | null>(null);
  const search = useDebounced(filters.q);
  const overview = useOverview(ENDPOINTS.collections, collectionQuery(filters, search, page, todayIso));
  const selection = useSelection(overview.data?.data.map((row) => row.id) ?? []);
  const period = periodOf(filters, todayIso);
  const month = fullMonth(period);

  const patch = (changes: Partial<CollectionFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const download = (rows: readonly CollectionRow[], truncated = false) => {
    downloadCsv("encaissements.csv", toCsv(COLLECTION_CSV_HEADER, rows.map(collectionCsvRow)));
    notify({ title: truncated ? "Export partiel" : "Export prêt", description: `${plural(rows.length, "encaissement exporté", "encaissements exportés")} dans encaissements.csv.` });
  };

  const exportAll = async () => {
    if (!client || organizationId === null) return;
    setExporting(true);
    try {
      const { rows, truncated } = await collectPages((index, perPage) => fetchOverview(client, organizationId, ENDPOINTS.collections, { ...collectionQuery(filters, filters.q, index, todayIso), per_page: perPage }));
      download(rows, truncated);
    } catch (error: unknown) {
      notify({ tone: "danger", title: "Export impossible", description: errorMessage(error) });
    } finally {
      setExporting(false);
    }
  };

  const confirmCancel = async (row: CollectionRow, reason: string) => {
    try {
      await cancel.mutateAsync({ id: row.id, reason });
      setCancelling(null);
      notify({ title: "Paiement annulé", description: `${amount(row.amount)} contrepassés au grand livre.` });
    } catch (error: unknown) {
      setCancelling(null);
      notify({ tone: "danger", title: "Annulation impossible", description: errorMessage(error) });
    }
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={BREADCRUMB}
        title="Encaissements"
        count={overview.data?.meta.tabs.received}
        subtitle="Loyers et charges reçus, sur le compte des mandants. Les honoraires sont retenus à chaque encaissement."
        actions={
          <>
            <ExportButton onExport={() => { void exportAll(); }} disabled={exporting || overview.data === undefined} />
            {banking ? (
              <Button variant="secondary" onClick={() => { push(bankingPaths.import); }}>
                <Icon icon={Upload} />
                Importer un relevé
              </Button>
            ) : null}
            {permissions.recordPayment ? (
              <Button onClick={() => { push(agenceRoutes.encaissementNew); }}>
                <Icon icon={Plus} />
                Saisir un paiement
              </Button>
            ) : null}
            <RowMenu label="Autres actions sur les encaissements" items={[{ id: "history", label: "Tous les paiements, toutes périodes", icon: Wallet, href: rentPaths.payments }]} />
          </>
        }
      />

      <OverviewState overview={overview} label="La liste des encaissements">
        {(list: Collections) => {
          const { kpis, tabs, choices, totals, comparison } = list.meta;
          const meta = list.meta;
          const currency = totals.amount.currency;
          const selected = list.data.filter((row) => selection.isSelected(row.id));
          const range = `${formatDay(meta.period.from)} → ${formatDay(meta.period.to)}`;
          const amounts = amountRangeText(filters, currency);
          const methodText = filters.methods.map((method) => METHOD_LABELS[method]).join(", ");
          const groups = [
            { id: "mandant", label: "Mandant", value: filters.mandant, options: choices.mandants.map((item) => ({ value: item.id, label: item.label })), set: (value: string) => { patch({ mandant: value }); } },
            { id: "property", label: "Bien ou adresse", value: filters.property, options: choices.properties.map((item) => ({ value: item.id, label: item.label })), set: (value: string) => { patch({ property: value }); } },
          ];
          const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? "sélection";
          const applied = [
            ...(filters.methods.length === 0 ? [] : [{ id: "method", label: "Mode", value: methodText, onRemove: () => { patch({ methods: [] }); } }]),
            ...groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: group.label, value: labelOf(group), onRemove: () => { group.set(""); } })),
            ...(amounts === "" ? [] : [{ id: "amount", label: "Montant", value: amounts, onRemove: () => { patch({ amountMin: null, amountMax: null }); } }]),
          ];
          const periodToken = { id: "period", label: "Période", value: range, onRemove: () => { patch({ preset: "month", from: "", to: "" }); } };
          const tokens = filters.preset === "month" && applied.length === 0 ? [] : [periodToken, ...applied];
          const first = kpis.to_reconcile.first;

          return (
            <>
              <KpiGrid>
                <KpiCard
                  icon={Coins}
                  label={month === null ? "Encaissé sur la période" : `Encaissé en ${monthName(`${month}-01`)}`}
                  value={cash(kpis.collected.amount)}
                  detail={
                    comparison === null
                      ? `sur ${cash(kpis.called.amount)} appelés${month === null ? ` en ${monthName(`${kpis.called.month}-01`)}` : ""}${kpis.called.rate_percent === null ? "" : ` · ${String(kpis.called.rate_percent)} %`}`
                      : `${cash(comparison.amount)} du ${formatDay(comparison.from)} au ${formatDay(comparison.to)}`
                  }
                />
                <KpiCard icon={Percent} label="Honoraires retenus" value={kpis.fees.amount === null ? "—" : cash(kpis.fees.amount)} detail={kpis.fees.amount === null ? "non calculables" : kpis.fees.source === null ? "aucun mandat concerné" : FEE_SOURCES[kpis.fees.source]} />
                <KpiCard
                  icon={Wallet}
                  label={month === null ? `Reste à encaisser ${ofMonth(`${kpis.remaining.month}-01`)}` : "Reste à encaisser"}
                  value={cash(kpis.remaining.amount)}
                  detail={plural(kpis.remaining.tenants, "locataire", "locataires")}
                  tone={kpis.remaining.amount.amount > 0 ? "danger" : "default"}
                  action="Voir les dettes"
                  onSelect={() => { push(agenceRoutes.impayes); }}
                />
                <KpiCard
                  icon={GitCompare}
                  label="À rapprocher"
                  value={kpis.to_reconcile.count}
                  detail={first === null ? "rien en attente" : reconcileText(first.method, first.tenant)}
                  {...(kpis.to_reconcile.count === 0 ? {} : { action: "Rapprocher", onSelect: () => { if (banking) push(bankingPaths.lines); else patch({ tab: "to_reconcile" }); } })}
                />
              </KpiGrid>

              <ListCard aria-label="Liste des encaissements">
                <ListTabs
                  label="Filtrer les encaissements"
                  value={filters.tab}
                  onValueChange={(tab) => { patch({ tab: readCollectionFilters({ tab }).tab }); }}
                  tabs={COLLECTION_TABS.map((tab) => ({ value: tab, label: TAB_LABELS[tab], count: tabs[tab] }))}
                  end={<SavedViews screen="encaissements" filters={filters} onApply={(saved) => { setFilters(readCollectionFilters(saved)); setPage(1); selection.clear(); }} />}
                >
                  <FilterBar summary={`${plural(meta.total, "encaissement", "encaissements")} · ${cash(totals.amount)}`} end={<ColumnsMenu columns={COLLECTION_COLUMNS} visible={columns} onChange={setColumns} />}>
                    <ListSearch
                      label="Rechercher un encaissement"
                      placeholder="Locataire, bien, référence du virement…"
                      value={filters.q}
                      onChange={(q) => { patch({ q }); }}
                      fields={COLLECTION_SEARCH_FIELDS}
                      field={filters.searchIn}
                      onFieldChange={(searchIn) => { patch({ searchIn: readCollectionFilters({ searchIn }).searchIn }); }}
                    />
                    <PeriodFilter filters={filters} todayIso={todayIso} onChange={patch} />
                    <FilterButton label="Mode" {...(filters.methods.length === 0 ? {} : { count: filters.methods.length, onClear: () => { patch({ methods: [] }); } })}>
                      <FilterOptions label="Mode de paiement" options={choices.methods.map((method) => ({ value: method, label: METHOD_LABELS[method] }))} selected={filters.methods} onChange={(next) => { patch({ methods: next.filter(isMethod) }); }} />
                    </FilterButton>
                    {groups.map((group) => (
                      <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                        <FilterOptions label={group.label} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                      </FilterButton>
                    ))}
                    <AmountFilter range={filters} currency={currency} onChange={patch} />
                  </FilterBar>
                  <FilterTokens tokens={tokens} onClearAll={() => { patch({ preset: "month", from: "", to: "", compare: false, methods: [], mandant: "", property: "", amountMin: null, amountMax: null }); }} />
                  <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                    <Button variant="nav" size="sm" onClick={() => { download(selected); }}>Exporter la sélection</Button>
                  </SelectionBar>
                  {list.data.length === 0 ? (
                    <EmptyState icon={Landmark} title="Aucun encaissement" description={tokens.length > 0 || filters.q !== "" || filters.tab !== "received" ? "Aucun paiement ne correspond à ces filtres." : month === null ? "Aucun paiement reçu sur cette période." : `Aucun paiement reçu en ${monthLabel(month)}.`} />
                  ) : (
                    <EncaissementsApiTable rows={list.data} totals={totals} visible={columns} selection={selection} sort={filters} onSort={patch} onCancel={permissions.manage ? setCancelling : null} />
                  )}
                  <ListFooter
                    summary={pageSummary(meta, list.data.length)}
                    pageSize={filters.perPage}
                    onPageSizeChange={(perPage) => { patch({ perPage }); }}
                    page={meta.page}
                    hasPrevious={meta.page > 1}
                    hasNext={meta.page < meta.last_page}
                    onPrevious={() => { setPage(meta.page - 1); selection.clear(); }}
                    onNext={() => { setPage(meta.page + 1); selection.clear(); }}
                  />
                </ListTabs>
              </ListCard>
            </>
          );
        }}
      </OverviewState>
      <ReasonDialog
        open={cancelling !== null}
        title="Annuler ce paiement ?"
        description={cancelling === null ? "" : `Le paiement de ${amount(cancelling.amount)} reçu de ${payerName(cancelling)} le ${formatDay(cancelling.received_on)} sera contrepassé au grand livre et ses imputations closes. Une quittance devenue fausse sera déclarée nulle.`}
        confirmLabel="Annuler le paiement"
        placeholder="Ex. Chèque rejeté par la banque"
        loading={cancel.isPending}
        onConfirm={(reason) => { if (cancelling !== null) void confirmCancel(cancelling, reason); }}
        onClose={() => { setCancelling(null); }}
      />
    </>
  );
}
