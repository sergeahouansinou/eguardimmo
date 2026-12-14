"use client";

import { EcheancesLoyerPage, PendingReceiptsAction, batchMessage, errorMessage, rentPaths, useGestionNavigation, useInstallmentActions, useIssueDueNotices, useNotify, useRentPermissions } from "@eguardimmo/gestion";
import { SavedViews } from "@eguardimmo/shell";
import { Button, ColumnsMenu, ConfirmDialog, EmptyState, ExportButton, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar, useSelection } from "@eguardimmo/ui";
import { ArrowLeft, Banknote, CalendarDays, Coins, Home, MailCheck, Receipt, Send, Wallet } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { RowMenu } from "@/components/ui/RowMenu";
import { agenceRoutes } from "@/espace/routes";
import { localToday, useDebounced } from "@/features/portefeuille/api/listState";
import { plural } from "@/features/portefeuille/labels";
import { downloadCsv, toCsv } from "@/lib/csv";
import { monthName } from "@/lib/dates";
import { OverviewState } from "../parts";
import { ENDPOINTS, fetchOverview, useFinanceSession, useOverview } from "../queries";
import type { RentOverview, RentRow } from "../schemas";
import { capitalize, cash, collectPages, monthLabel, monthsAround, nextMonthName, pageSummary } from "../shared";
import { LETTING_LABEL, RENT_SEARCH_FIELDS, RENT_TABS, STATUS_OPTIONS, readRentFilters, rentQuery } from "./filters";
import type { RentFilters } from "./filters";
import { DEFAULT_RENT_COLUMNS, LoyersApiTable, RENT_COLUMNS } from "./LoyersApiTable";
import { RENT_CSV_HEADER, rentCsvRow } from "./view";

const HISTORY = "historique";
const BREADCRUMB = [{ label: "Finances" }, { label: "Loyers et quittances" }];

export function LoyersApiPage() {
  const { search } = useGestionNavigation();
  if (search.get("vue") !== HISTORY) return <LoyersContent />;
  return (
    <>
      <p>
        <Link href={rentPaths.installments} className="inline-flex items-center gap-1 text-body text-action-on-subtle hover:underline">
          <Icon icon={ArrowLeft} size={14} />
          Revenir aux loyers du mois
        </Link>
      </p>
      <EcheancesLoyerPage />
    </>
  );
}

function LoyersContent() {
  const todayIso = localToday();
  const { push } = useGestionNavigation();
  const notify = useNotify();
  const permissions = useRentPermissions();
  const issueDue = useIssueDueNotices();
  const installmentActions = useInstallmentActions();
  const { client, organizationId } = useFinanceSession();
  const [filters, setFilters] = useState<RentFilters>(() => readRentFilters({}, todayIso));
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(DEFAULT_RENT_COLUMNS);
  const [exporting, setExporting] = useState(false);
  const [calling, setCalling] = useState(false);
  const search = useDebounced(filters.q);
  const overview = useOverview(ENDPOINTS.rent, rentQuery(filters, search, page));
  const selection = useSelection(overview.data?.data.map((row) => row.id) ?? []);
  const nextMonth = nextMonthName(todayIso);

  const patch = (changes: Partial<RentFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const download = (rows: readonly RentRow[], truncated = false) => {
    downloadCsv("loyers.csv", toCsv(RENT_CSV_HEADER, rows.map(rentCsvRow)));
    notify({ title: truncated ? "Export partiel" : "Export prêt", description: `${plural(rows.length, "échéance exportée", "échéances exportées")} dans loyers.csv.` });
  };

  const exportAll = async () => {
    if (!client || organizationId === null) return;
    setExporting(true);
    try {
      const { rows, truncated } = await collectPages((index, perPage) => fetchOverview(client, organizationId, ENDPOINTS.rent, { ...rentQuery(filters, filters.q, index), per_page: perPage }));
      download(rows, truncated);
    } catch (error: unknown) {
      notify({ tone: "danger", title: "Export impossible", description: errorMessage(error) });
    } finally {
      setExporting(false);
    }
  };

  const callRents = async () => {
    setCalling(false);
    try {
      notify({ title: "Avis échus traités", description: batchMessage(await issueDue.mutateAsync(), { none: "Aucun avis à émettre.", one: "avis émis", many: "avis émis" }) });
    } catch (error: unknown) {
      notify({ tone: "danger", title: "Émission impossible", description: errorMessage(error) });
    }
  };

  const dueToCall = overview.data?.meta.due_to_call;
  const menu = [
    ...(permissions.recordPayment ? [{ id: "pay", label: "Enregistrer un paiement", icon: Banknote, href: rentPaths.newPayment() }] : []),
    { id: "history", label: "Toutes les échéances (bail, dates, annulées)", icon: CalendarDays, href: `${rentPaths.installments}?vue=${HISTORY}` },
    { id: "payments", label: "Paiements de loyer", icon: Wallet, href: rentPaths.payments },
    { id: "receipts", label: "Quittances", icon: Receipt, href: rentPaths.receipts },
  ];

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={BREADCRUMB}
        title="Loyers et quittances"
        count={overview.data?.meta.tabs.all}
        subtitle="Appels de loyer du mois, avis d’échéance et quittances. Une quittance part dès que le loyer est encaissé en entier."
        actions={
          <>
            <ExportButton onExport={() => { void exportAll(); }} disabled={exporting || overview.data === undefined} />
            {permissions.manage ? <PendingReceiptsAction label="Générer les quittances" /> : null}
            {permissions.manage ? (
              <Button loading={issueDue.isPending} onClick={() => { setCalling(true); }}>
                <Icon icon={Send} />
                {`Appeler les loyers de ${nextMonth}`}
              </Button>
            ) : null}
            <RowMenu label="Autres actions sur les loyers" items={menu} />
          </>
        }
      />

      <OverviewState overview={overview} label="La liste des loyers">
        {(list: RentOverview) => {
          const { kpis, tabs, choices, totals } = list.meta;
          const meta = list.meta;
          const month = monthLabel(filters.month);
          const selected = list.data.filter((row) => selection.isSelected(row.id));
          const groups = [
            { id: "status", label: "Statut", value: filters.status, options: STATUS_OPTIONS, set: (value: string) => { patch({ status: readRentFilters({ status: value }, todayIso).status }); } },
            { id: "letting", label: "Type de location", value: filters.letting, options: choices.letting_kinds.map((kind) => ({ value: kind, label: LETTING_LABEL[kind] ?? kind })), set: (value: string) => { patch({ letting: readRentFilters({ letting: value }, todayIso).letting }); } },
            { id: "mandant", label: "Mandant", value: filters.mandant, options: choices.mandants.map((item) => ({ value: item.id, label: item.label })), set: (value: string) => { patch({ mandant: value }); } },
            { id: "property", label: "Bien ou adresse", value: filters.property, options: choices.properties.map((item) => ({ value: item.id, label: item.label })), set: (value: string) => { patch({ property: value }); } },
          ];
          const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? group.value;
          const tokens = groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: group.label, value: labelOf(group), onRemove: () => { group.set(""); } }));
          const tabLabels = { all: capitalize(month), unpaid: "Impayées", receipts_pending: "Quittances à émettre" };

          return (
            <>
              <KpiGrid>
                <KpiCard icon={Home} label={`Appelé en ${monthName(`${filters.month}-01`)}`} value={cash(kpis.called.amount)} detail={plural(kpis.called.count, "échéance", "échéances")} />
                <KpiCard icon={Coins} label="Encaissé" value={cash(kpis.collected.amount)} detail={kpis.collected.rate_percent === null ? "rien d’appelé" : `${String(kpis.collected.rate_percent)} %`} />
                <KpiCard
                  icon={Wallet}
                  label="Reste dû"
                  value={cash(kpis.outstanding.amount)}
                  detail={plural(kpis.outstanding.count, "échéance", "échéances")}
                  tone={kpis.outstanding.amount.amount > 0 ? "danger" : "default"}
                  action="Voir les dettes"
                  onSelect={() => { push(agenceRoutes.impayes); }}
                />
                <KpiCard icon={MailCheck} label="Quittances émises" value={kpis.receipts.issued} detail={`${String(kpis.receipts.awaiting_payment)} en attente de paiement`} />
              </KpiGrid>

              <ListCard aria-label="Liste des loyers">
                <ListTabs
                  label="Filtrer les loyers"
                  value={filters.tab}
                  onValueChange={(tab) => { patch({ tab: readRentFilters({ tab }, todayIso).tab }); }}
                  tabs={RENT_TABS.map((tab) => ({ value: tab, label: tabLabels[tab], count: tabs[tab] }))}
                  end={<SavedViews screen="loyers" filters={filters} onApply={(saved) => { setFilters(readRentFilters(saved, todayIso)); setPage(1); selection.clear(); }} />}
                >
                  <FilterBar summary={plural(meta.total, "résultat", "résultats")} end={<ColumnsMenu columns={RENT_COLUMNS} visible={columns} onChange={setColumns} />}>
                    <ListSearch
                      label="Rechercher un loyer"
                      placeholder="Locataire, bien, adresse…"
                      value={filters.q}
                      onChange={(q) => { patch({ q }); }}
                      fields={RENT_SEARCH_FIELDS}
                      field={filters.searchIn}
                      onFieldChange={(searchIn) => { patch({ searchIn: readRentFilters({ searchIn }, todayIso).searchIn }); }}
                    />
                    <FilterButton label="Période" value={month}>
                      <FilterOptions label="Mois" options={monthsAround(todayIso, filters.month)} selected={[filters.month]} onChange={(next) => { patch({ month: next.at(-1) ?? filters.month }); }} single />
                    </FilterButton>
                    {groups.map((group) => (
                      <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                        <FilterOptions label={group.label} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                      </FilterButton>
                    ))}
                  </FilterBar>
                  <FilterTokens tokens={tokens} onClearAll={() => { patch({ status: "", letting: "", mandant: "", property: "" }); }} />
                  <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                    <Button variant="nav" size="sm" onClick={() => { download(selected); }}>Exporter la sélection</Button>
                  </SelectionBar>
                  {list.data.length === 0 ? (
                    <EmptyState icon={Home} title="Aucun loyer" description={tokens.length > 0 || filters.q !== "" || filters.tab !== "all" ? "Aucune échéance ne correspond à ces filtres." : `Aucune échéance pour ${month}.`} />
                  ) : (
                    <LoyersApiTable rows={list.data} totals={totals} visible={columns} selection={selection} sort={filters} onSort={patch} actionsFor={installmentActions.actionsFor} />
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
      {installmentActions.dialogs}
      <ConfirmDialog
        open={calling}
        onOpenChange={setCalling}
        title="Émettre les avis échus ?"
        description={`Un avis est émis, numéroté et inscrit au grand livre pour chaque échéance à venir dont la date d’avis est atteinte (100 au plus à la fois).${dueToCall === undefined ? "" : ` ${plural(dueToCall, "échéance est concernée", "échéances sont concernées")} aujourd’hui.`}`}
        confirmLabel="Émettre les avis"
        loading={issueDue.isPending}
        onConfirm={() => { void callRents(); }}
      />
    </>
  );
}
