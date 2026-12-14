"use client";

import { FacturationFacturesPage, errorMessage, invoicingPaths, useGestionNavigation, useInvoiceActions, useInvoicingPermissions, useNotify } from "@eguardimmo/gestion";
import { SavedViews } from "@eguardimmo/shell";
import { Button, ColumnsMenu, DateRangeField, EmptyState, ExportButton, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar, useSelection } from "@eguardimmo/ui";
import { ArrowLeft, Clock, FilePen, FileText, Files, Hourglass, Plus, ReceiptText } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { RowMenu } from "@/components/ui/RowMenu";
import { useDebounced } from "@/features/portefeuille/api/listState";
import { plural } from "@/features/portefeuille/labels";
import { downloadCsv, toCsv } from "@/lib/csv";
import { formatDay, monthName } from "@/lib/dates";
import { AmountFilter, amountRangeText } from "../AmountFilter";
import { OverviewState } from "../parts";
import { ENDPOINTS, fetchOverview, useFinanceSession, useOverview } from "../queries";
import type { InvoiceOverview, InvoiceRow } from "../schemas";
import { cash, collectPages, pageSummary } from "../shared";
import { DEFAULT_INVOICE_COLUMNS, FacturesApiTable, INVOICE_COLUMNS } from "./FacturesApiTable";
import { INVOICE_SEARCH_FIELDS, INVOICE_STATE_OPTIONS, INVOICE_TABS, invalidRange, invoiceQuery, readInvoiceFilters } from "./filters";
import type { InvoiceFilters } from "./filters";
import { INVOICE_CSV_HEADER, invoiceCsvRow } from "./view";

const HISTORY = "historique";
const BREADCRUMB = [{ label: "Finances" }, { label: "Factures" }];
const TAB_LABELS = { all: "Toutes", draft: "Brouillons", sent: "Émises", overdue: "En retard", paid: "Réglées" };

export function FacturesApiPage() {
  const { search } = useGestionNavigation();
  if (search.get("vue") !== HISTORY) return <FacturesContent initialParty={search.get("destinataire") ?? ""} />;
  return (
    <>
      <p>
        <Link href={invoicingPaths.invoices} className="inline-flex items-center gap-1 text-body text-action-on-subtle hover:underline">
          <Icon icon={ArrowLeft} size={14} />
          Revenir aux factures
        </Link>
      </p>
      <FacturationFacturesPage />
    </>
  );
}

const rangeText = (from: string, to: string): string => {
  if (from !== "" && to !== "") return `${formatDay(from)} → ${formatDay(to)}`;
  if (from !== "") return `depuis le ${formatDay(from)}`;
  return to === "" ? "" : `jusqu’au ${formatDay(to)}`;
};

function FacturesContent({ initialParty }: { initialParty: string }) {
  const { push } = useGestionNavigation();
  const notify = useNotify();
  const permissions = useInvoicingPermissions();
  const invoiceActions = useInvoiceActions();
  const { client, organizationId } = useFinanceSession();
  const [filters, setFilters] = useState<InvoiceFilters>(() => readInvoiceFilters({ party: initialParty }));
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(DEFAULT_INVOICE_COLUMNS);
  const [exporting, setExporting] = useState(false);
  const search = useDebounced(filters.q);
  const overview = useOverview(ENDPOINTS.invoices, invoiceQuery(filters, search, page));
  const selection = useSelection(overview.data?.data.map((row) => row.id) ?? []);

  const patch = (changes: Partial<InvoiceFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const download = (rows: readonly InvoiceRow[], truncated = false) => {
    downloadCsv("factures.csv", toCsv(INVOICE_CSV_HEADER, rows.map(invoiceCsvRow)));
    notify({ title: truncated ? "Export partiel" : "Export prêt", description: `${plural(rows.length, "facture exportée", "factures exportées")} dans factures.csv.` });
  };

  const exportAll = async () => {
    if (!client || organizationId === null) return;
    setExporting(true);
    try {
      const { rows, truncated } = await collectPages((index, perPage) => fetchOverview(client, organizationId, ENDPOINTS.invoices, { ...invoiceQuery(filters, filters.q, index), per_page: perPage }));
      download(rows, truncated);
    } catch (error: unknown) {
      notify({ tone: "danger", title: "Export impossible", description: errorMessage(error) });
    } finally {
      setExporting(false);
    }
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={BREADCRUMB}
        title="Factures"
        count={overview.data?.meta.tabs.all}
        subtitle="Factures d’honoraires et de prestations adressées aux mandants. Numérotation continue, aucune facture émise ne se supprime."
        actions={
          <>
            <ExportButton onExport={() => { void exportAll(); }} disabled={exporting || overview.data === undefined} />
            {permissions.write ? (
              <Button onClick={() => { push(invoicingPaths.newInvoice(filters.party || undefined)); }}>
                <Icon icon={Plus} />
                Nouvelle facture
              </Button>
            ) : null}
            <RowMenu label="Autres actions sur les factures" items={[{ id: "history", label: "Liste détaillée (année, brouillons abandonnés)", icon: Files, href: `${invoicingPaths.invoices}?vue=${HISTORY}` }]} />
          </>
        }
      />

      <OverviewState overview={overview} label="La liste des factures">
        {(list: InvoiceOverview) => {
          const { kpis, tabs, choices, totals } = list.meta;
          const meta = list.meta;
          const currency = totals.total_gross.currency;
          const selected = list.data.filter((row) => selection.isSelected(row.id));
          const period = rangeText(filters.from, filters.to);
          const amounts = amountRangeText(filters, currency);
          const parties = choices.recipients.map((item) => ({ value: item.id, label: item.label }));
          const groups = [
            { id: "party", label: "Mandant", value: filters.party, options: parties, set: (value: string) => { patch({ party: value }); } },
            { id: "state", label: "Statut", value: filters.state, options: INVOICE_STATE_OPTIONS, set: (value: string) => { patch({ state: readInvoiceFilters({ state: value }).state }); } },
          ];
          const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? "sélection";
          const tokens = [
            ...(period === "" ? [] : [{ id: "date", label: "Date", value: period, onRemove: () => { patch({ from: "", to: "" }); } }]),
            ...groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: group.label, value: labelOf(group), onRemove: () => { group.set(""); } })),
            ...(amounts === "" ? [] : [{ id: "amount", label: "Montant", value: amounts, onRemove: () => { patch({ amountMin: null, amountMax: null }); } }]),
          ];

          return (
            <>
              <KpiGrid>
                <KpiCard icon={ReceiptText} label={`Facturé en ${monthName(`${kpis.invoiced.month}-01`)}`} value={`${cash(kpis.invoiced.amount)} TTC`} detail={plural(kpis.invoiced.count, "facture", "factures")} />
                <KpiCard icon={Hourglass} label="À encaisser" value={cash(kpis.receivable.amount)} detail={plural(kpis.receivable.count, "facture", "factures")} />
                <KpiCard icon={Clock} label="En retard" value={cash(kpis.overdue.amount)} detail={plural(kpis.overdue.count, "facture", "factures")} tone={kpis.overdue.count > 0 ? "danger" : "default"} />
                <KpiCard icon={FilePen} label="Brouillons" value={kpis.drafts.count} detail="à valider" />
              </KpiGrid>

              <ListCard aria-label="Liste des factures">
                <ListTabs
                  label="Filtrer les factures"
                  value={filters.tab}
                  onValueChange={(tab) => { patch({ tab: readInvoiceFilters({ tab }).tab }); }}
                  tabs={INVOICE_TABS.map((tab) => ({ value: tab, label: TAB_LABELS[tab], count: tabs[tab] }))}
                  end={<SavedViews screen="factures" filters={filters} onApply={(saved) => { setFilters(readInvoiceFilters(saved)); setPage(1); selection.clear(); }} />}
                >
                  <FilterBar summary={plural(meta.total, "résultat", "résultats")} end={<ColumnsMenu columns={INVOICE_COLUMNS} visible={columns} onChange={setColumns} />}>
                    <ListSearch
                      label="Rechercher une facture"
                      placeholder="Numéro, mandant, objet…"
                      value={filters.q}
                      onChange={(q) => { patch({ q }); }}
                      fields={INVOICE_SEARCH_FIELDS}
                      field={filters.searchIn}
                      onFieldChange={(searchIn) => { patch({ searchIn: readInvoiceFilters({ searchIn }).searchIn }); }}
                    />
                    <FilterButton label="Date" {...(period === "" ? {} : { value: period, onClear: () => { patch({ from: "", to: "" }); } })}>
                      <DateRangeField
                        legend="Date de la facture"
                        from={filters.from}
                        to={filters.to}
                        onFromChange={(from) => { patch({ from }); }}
                        onToChange={(to) => { patch({ to }); }}
                        {...(invalidRange(filters) ? { error: "La date de fin précède la date de début." } : {})}
                      />
                    </FilterButton>
                    {groups.map((group) => (
                      <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                        <FilterOptions label={group.label} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                      </FilterButton>
                    ))}
                    <AmountFilter range={filters} currency={currency} onChange={patch} />
                  </FilterBar>
                  <FilterTokens tokens={tokens} onClearAll={() => { patch({ from: "", to: "", party: "", state: "", amountMin: null, amountMax: null }); }} />
                  <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                    <Button variant="nav" size="sm" onClick={() => { download(selected); }}>Exporter la sélection</Button>
                  </SelectionBar>
                  {list.data.length === 0 ? (
                    <EmptyState icon={FileText} title="Aucune facture" description={tokens.length > 0 || filters.q !== "" || filters.tab !== "all" ? "Aucune facture ne correspond à ces filtres." : "Les factures d’honoraires et de prestations apparaîtront ici."} />
                  ) : (
                    <FacturesApiTable rows={list.data} totals={totals} visible={columns} selection={selection} sort={filters} onSort={patch} actionsFor={invoiceActions.actionsFor} />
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
      {invoiceActions.dialogs}
    </>
  );
}
