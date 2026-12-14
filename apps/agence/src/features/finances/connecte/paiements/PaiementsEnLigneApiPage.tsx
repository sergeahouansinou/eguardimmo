"use client";

import { PaymentAccountCard, TenantOnlinePaymentsPage, errorMessage, useGestionNavigation, useNotify, useTenantRequestsPermissions } from "@eguardimmo/gestion";
import { SavedViews } from "@eguardimmo/shell";
import { Button, ColumnsMenu, DateRangeField, Dialog, DialogContent, EmptyState, ExportButton, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar, useSelection } from "@eguardimmo/ui";
import { ArrowLeft, CircleCheck, CircleX, CreditCard, Landmark, Loader, Percent, Rows3 } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { RowMenu } from "@/components/ui/RowMenu";
import { agenceRoutes } from "@/espace/routes";
import { useDebounced } from "@/features/portefeuille/api/listState";
import { plural } from "@/features/portefeuille/labels";
import { downloadCsv, toCsv } from "@/lib/csv";
import { formatDay } from "@/lib/dates";
import { OverviewState } from "../parts";
import { ENDPOINTS, fetchOverview, useFinanceSession, useOverview } from "../queries";
import type { OnlineOverview, OnlineRow } from "../schemas";
import { cash, collectPages, pageSummary } from "../shared";
import { ONLINE_METHOD_OPTIONS, ONLINE_SEARCH_FIELDS, ONLINE_STATE_OPTIONS, ONLINE_TABS, invalidOnlineRange, onlineQuery, readOnlineFilters } from "./filters";
import type { OnlineFilters } from "./filters";
import { DEFAULT_ONLINE_COLUMNS, ONLINE_COLUMNS, PaiementsEnLigneApiTable } from "./PaiementsEnLigneApiTable";
import { ONLINE_CSV_HEADER, onlineCsvRow } from "./view";

const HISTORY = "historique";
const BREADCRUMB = [{ label: "Finances" }, { label: "Paiements en ligne" }];
const TAB_LABELS = { all: "Tous", paid: "Payés", processing: "En cours", failed: "Échoués" };

export function PaiementsEnLigneApiPage() {
  const { search } = useGestionNavigation();
  if (search.get("bail") === null && search.get("vue") !== HISTORY) return <PaiementsContent />;
  return (
    <>
      <p>
        <Link href={agenceRoutes.paiementsEnLigne} className="inline-flex items-center gap-1 text-body text-action-on-subtle hover:underline">
          <Icon icon={ArrowLeft} size={14} />
          Revenir à tous les paiements en ligne
        </Link>
      </p>
      <TenantOnlinePaymentsPage />
    </>
  );
}

const rangeText = (from: string, to: string): string => {
  if (from !== "" && to !== "") return `${formatDay(from)} → ${formatDay(to)}`;
  if (from !== "") return `depuis le ${formatDay(from)}`;
  return to === "" ? "" : `jusqu’au ${formatDay(to)}`;
};

function PaiementsContent() {
  const notify = useNotify();
  const permissions = useTenantRequestsPermissions();
  const { client, organizationId } = useFinanceSession();
  const [filters, setFilters] = useState<OnlineFilters>(() => readOnlineFilters({}));
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(DEFAULT_ONLINE_COLUMNS);
  const [exporting, setExporting] = useState(false);
  const [account, setAccount] = useState(false);
  const search = useDebounced(filters.q);
  const overview = useOverview(ENDPOINTS.online, onlineQuery(filters, search, page));
  const selection = useSelection(overview.data?.data.map((row) => row.id) ?? []);

  const patch = (changes: Partial<OnlineFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const download = (rows: readonly OnlineRow[], truncated = false) => {
    downloadCsv("paiements-en-ligne.csv", toCsv(ONLINE_CSV_HEADER, rows.map(onlineCsvRow)));
    notify({ title: truncated ? "Export partiel" : "Export prêt", description: `${plural(rows.length, "paiement exporté", "paiements exportés")} dans paiements-en-ligne.csv.` });
  };

  const exportAll = async () => {
    if (!client || organizationId === null) return;
    setExporting(true);
    try {
      const { rows, truncated } = await collectPages((index, perPage) => fetchOverview(client, organizationId, ENDPOINTS.online, { ...onlineQuery(filters, filters.q, index), per_page: perPage }));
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
        title="Paiements en ligne"
        count={overview.data?.meta.tabs.all}
        subtitle="Loyers payés par les locataires depuis leur espace. L’encaissement n’est enregistré qu’une fois confirmé par le prestataire de paiement."
        actions={
          <>
            <ExportButton onExport={() => { void exportAll(); }} disabled={exporting || overview.data === undefined} />
            {permissions.manageAccount ? (
              <Button variant="secondary" onClick={() => { setAccount(true); }}>
                <Icon icon={Landmark} />
                Compte de paiement
              </Button>
            ) : null}
            <RowMenu label="Autres actions sur les paiements en ligne" items={[{ id: "history", label: "Liste détaillée (référence du prestataire)", icon: Rows3, href: `${agenceRoutes.paiementsEnLigne}?vue=${HISTORY}` }]} />
          </>
        }
      />

      <OverviewState overview={overview} label="La liste des paiements en ligne">
        {(list: OnlineOverview) => {
          const { kpis, tabs, choices } = list.meta;
          const meta = list.meta;
          const selected = list.data.filter((row) => selection.isSelected(row.id));
          const period = rangeText(filters.from, filters.to);
          const latest = kpis.failed.latest;
          const groups = [
            { id: "method", label: "Moyen", value: filters.method, options: ONLINE_METHOD_OPTIONS, set: (value: string) => { patch({ method: readOnlineFilters({ method: value }).method }); } },
            { id: "state", label: "Statut", value: filters.state, options: ONLINE_STATE_OPTIONS, set: (value: string) => { patch({ state: readOnlineFilters({ state: value }).state }); } },
            { id: "property", label: "Bien ou adresse", value: filters.property, options: choices.properties.map((item) => ({ value: item.id, label: item.label })), set: (value: string) => { patch({ property: value }); } },
          ];
          const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? "sélection";
          const tokens = [
            ...(period === "" ? [] : [{ id: "period", label: "Période", value: period, onRemove: () => { patch({ from: "", to: "" }); } }]),
            ...groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: group.label, value: labelOf(group), onRemove: () => { group.set(""); } })),
          ];

          return (
            <>
              <KpiGrid>
                <KpiCard icon={CircleCheck} label="Payé en ligne ce mois" value={cash(kpis.paid.amount)} detail={plural(kpis.paid.count, "paiement", "paiements")} />
                <KpiCard icon={Loader} label="En cours" value={cash(kpis.processing.amount)} detail={plural(kpis.processing.count, "paiement", "paiements")} />
                <KpiCard
                  icon={CircleX}
                  label="Échoués"
                  value={kpis.failed.count}
                  detail={latest === null ? "aucun ce mois" : `${latest.tenant ?? "Locataire inconnu"}, ${latest.method === "card" ? "carte refusée" : "prélèvement refusé"}`}
                  tone={kpis.failed.count > 0 ? "danger" : "default"}
                  {...(kpis.failed.count === 0 ? {} : { action: "Voir", onSelect: () => { patch({ tab: "failed" }); } })}
                />
                <KpiCard icon={Percent} label="Frais" value={cash(kpis.fees.amount)} detail={kpis.fees.pending_count === 0 ? "déduits des versements" : `${plural(kpis.fees.pending_count, "relevé", "relevés")} en attente`} />
              </KpiGrid>

              <ListCard aria-label="Liste des paiements en ligne">
                <ListTabs
                  label="Filtrer les paiements en ligne"
                  value={filters.tab}
                  onValueChange={(tab) => { patch({ tab: readOnlineFilters({ tab }).tab }); }}
                  tabs={ONLINE_TABS.map((tab) => ({ value: tab, label: TAB_LABELS[tab], count: tabs[tab] }))}
                  end={<SavedViews screen="paiements-en-ligne" filters={filters} onApply={(saved) => { setFilters(readOnlineFilters(saved)); setPage(1); selection.clear(); }} />}
                >
                  <FilterBar summary={plural(meta.total, "résultat", "résultats")} end={<ColumnsMenu columns={ONLINE_COLUMNS} visible={columns} onChange={setColumns} />}>
                    <ListSearch
                      label="Rechercher un paiement en ligne"
                      placeholder="Locataire, bien, référence…"
                      value={filters.q}
                      onChange={(q) => { patch({ q }); }}
                      fields={ONLINE_SEARCH_FIELDS}
                      field={filters.searchIn}
                      onFieldChange={(searchIn) => { patch({ searchIn: readOnlineFilters({ searchIn }).searchIn }); }}
                    />
                    <FilterButton label="Période" {...(period === "" ? {} : { value: period, onClear: () => { patch({ from: "", to: "" }); } })}>
                      <DateRangeField
                        legend="Date de lancement"
                        from={filters.from}
                        to={filters.to}
                        onFromChange={(from) => { patch({ from }); }}
                        onToChange={(to) => { patch({ to }); }}
                        {...(invalidOnlineRange(filters) ? { error: "La date de fin précède la date de début." } : {})}
                      />
                    </FilterButton>
                    {groups.map((group) => (
                      <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                        <FilterOptions label={group.label} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                      </FilterButton>
                    ))}
                  </FilterBar>
                  <FilterTokens tokens={tokens} onClearAll={() => { patch({ from: "", to: "", method: "", state: "", property: "" }); }} />
                  <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                    <Button variant="nav" size="sm" onClick={() => { download(selected); }}>Exporter la sélection</Button>
                  </SelectionBar>
                  {list.data.length === 0 ? (
                    <EmptyState icon={CreditCard} title="Aucun paiement en ligne" description={tokens.length > 0 || filters.q !== "" || filters.tab !== "all" ? "Aucun paiement ne correspond à ces filtres." : "Les paiements lancés par vos locataires apparaîtront ici."} />
                  ) : (
                    <PaiementsEnLigneApiTable rows={list.data} visible={columns} selection={selection} sort={filters} onSort={patch} />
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
      <Dialog open={account} onOpenChange={setAccount}>
        <DialogContent title="Compte de paiement" description="Le compte qui reçoit les loyers payés en ligne." className="max-w-[560px]">
          {account ? <div className="p-4"><PaymentAccountCard /></div> : null}
        </DialogContent>
      </Dialog>
    </>
  );
}
