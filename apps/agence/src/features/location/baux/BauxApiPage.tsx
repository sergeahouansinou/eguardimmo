"use client";

import { SavedViews } from "@eguardimmo/shell";
import { bauxPaths, tenantRequestsPaths, useNotify } from "@eguardimmo/gestion";
import {
  Alert,
  Button,
  ColumnsMenu,
  EmptyState,
  ExportButton,
  FilterBar,
  FilterButton,
  FilterOptions,
  FilterTokens,
  Icon,
  KpiCard,
  KpiGrid,
  ListCard,
  ListFooter,
  ListSearch,
  ListTabs,
  PageHeader,
  SelectionBar,
  useSelection,
} from "@eguardimmo/ui";
import { AlertCircle, CalendarClock, FilePen, FilePlus, FileStack, TrendingUp } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { QueryState } from "@/components/ui/QueryState";
import { localToday, useDebounced } from "@/features/portefeuille/api/listState";
import { amountText, dayText, roundedAmountText } from "@/features/portefeuille/api/reportingFormat";
import { plural } from "@/features/portefeuille/labels";
import { downloadCsv, toCsv } from "@/lib/csv";
import { formatDay } from "@/lib/dates";
import { LEASE_STATE_TEXT, names, unitLineText } from "../api/format";
import { useLeaseList, useLocation } from "../api/queries";
import { leaseStateSchema, lettingSchema } from "../api/schemas";
import type { LeaseList, LeaseRow } from "../api/schemas";
import { BauxApiTable, DEFAULT_LEASE_COLUMNS, LEASE_COLUMNS } from "./BauxApiTable";
import { DEFAULT_LEASE_FILTERS, LEASE_SEARCH_FIELDS, LEASE_VIEWS, endWindowChoices, leaseQuery, readLeaseFilters } from "./bauxFilters";
import type { LeaseFilters } from "./bauxFilters";
import { isRemovableDraft, useLeaseActions } from "./LeaseActions";

const EXPORT_PAGE_SIZE = 100;
const EXPORT_MAX_PAGES = 50;

const VIEW_LABELS: Record<LeaseFilters["view"], string> = {
  running: "En cours",
  late: "Loyer en retard",
  notice: "Préavis",
  to_revise: "À réviser",
  ended: "Terminés",
  upcoming: "À venir",
  draft: "Brouillons",
  archived: "Archivés",
};

const OPTIONAL_VIEWS: readonly LeaseFilters["view"][] = ["upcoming", "draft", "archived"];

function runningDetail(running: LeaseList["kpis"]["running"]): string {
  const parts = [
    running.unfurnished > 0 ? plural(running.unfurnished, "vide", "vides") : null,
    running.furnished > 0 ? plural(running.furnished, "meublé", "meublés") : null,
    running.other > 0 ? plural(running.other, "autre", "autres") : null,
  ].filter((part) => part !== null);
  return parts.join(", ") || "aucun bail";
}

const tenantsOfBrief = (leases: LeaseList["kpis"]["ending"]["leases"], empty: string): string =>
  leases.map((lease) => lease.tenants.join(", ") || lease.reference).join(", ") || empty;

function NextNotice() {
  const query = useLeaseList({ view: "notice", sort: "end", direction: "asc", page: 1, per_page: 1 });
  const lease = query.data?.data[0];
  const count = query.data?.counts.notice ?? 0;
  if (lease === undefined) return null;
  const departure = lease.departure_on ?? lease.end_date;
  const others = count - 1;

  return (
    <Alert tone="warning" title={`Bail de ${names(lease.tenants)}${departure === null ? "" : `, fin le ${formatDay(departure)}`}`}>
      Préavis donné. Vérifier l’état des lieux de sortie.
      {others > 0 ? ` ${plural(others, "autre préavis en cours", "autres préavis en cours")}.` : ""}
      <div className="mt-1">
        <Button asChild variant="secondary" size="sm">
          <Link href={bauxPaths.exit(lease.id)}>Ouvrir</Link>
        </Button>
      </div>
    </Alert>
  );
}

export function BauxApiPage() {
  const notify = useNotify();
  const { source, canWrite } = useLocation();
  const [filters, setFilters] = useState<LeaseFilters>(DEFAULT_LEASE_FILTERS);
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(DEFAULT_LEASE_COLUMNS);
  const [exporting, setExporting] = useState(false);
  const search = useDebounced(filters.q);
  const todayIso = localToday();
  const query = useLeaseList(leaseQuery(filters, search, page, todayIso));
  const selection = useSelection(query.data?.data.map((row) => row.id) ?? []);
  const actions = useLeaseActions({ onDeleted: () => { selection.clear(); } });

  const patch = (changes: Partial<LeaseFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const download = (rows: readonly LeaseRow[]) => {
    downloadCsv(
      "baux.csv",
      toCsv(
        ["Référence", "Bien", "Locataires", "Début", "Fin", "Loyer", "Charges", "Dette", "Statut"],
        rows.map((row) => [
          row.reference,
          unitLineText(row.unit),
          names(row.tenants),
          dayText(row.start_date),
          dayText(row.end_date),
          row.rent === null ? "" : amountText(row.rent.rent),
          row.rent === null ? "" : amountText(row.rent.charges),
          row.debt === null ? "" : amountText(row.debt.amount),
          LEASE_STATE_TEXT[row.state].label,
        ]),
      ),
    );
    notify({ title: "Export prêt", description: `${plural(rows.length, "bail exporté", "baux exportés")} dans baux.csv.` });
  };

  const exportAll = async () => {
    if (source === null) return;
    setExporting(true);
    try {
      const rows: LeaseRow[] = [];
      for (let index = 1; index <= EXPORT_MAX_PAGES; index += 1) {
        const result = await source.leases({ ...leaseQuery(filters, filters.q, index, todayIso), per_page: EXPORT_PAGE_SIZE });
        rows.push(...result.data);
        if (index >= result.meta.last_page) break;
      }
      download(rows);
    } catch (error: unknown) {
      notify({ tone: "danger", title: "Export impossible", description: error instanceof Error ? error.message : "Réessayez dans un instant." });
    } finally {
      setExporting(false);
    }
  };

  return (
    <>
      <QueryState query={query} label="La liste des baux">
        {(list) => {
          const { kpis, counts, meta, facets } = list;
          const selected = list.data.filter((row) => selection.isSelected(row.id));
          const first = meta.total === 0 ? 0 : (meta.page - 1) * meta.per_page + 1;
          const facetOptions = (items: LeaseList["facets"]["mandants"]) => items.map((item) => ({ value: item.id, label: item.label }));
          const groups = [
            { id: "letting", label: "Type de location", value: filters.letting, options: lettingSchema.options.map((value) => ({ value, label: value === "furnished" ? "Meublé" : "Vide" })), set: (value: string) => { patch({ letting: readLeaseFilters({ letting: value }).letting }); } },
            { id: "state", label: "Statut", value: filters.state, options: leaseStateSchema.options.map((value) => ({ value, label: LEASE_STATE_TEXT[value].label })), set: (value: string) => { patch({ state: readLeaseFilters({ state: value }).state }); } },
            { id: "end", label: "Fin du bail", value: filters.end, options: endWindowChoices(todayIso), set: (value: string) => { patch({ end: readLeaseFilters({ end: value }).end }); } },
            { id: "mandant", label: "Mandant", value: filters.mandant, options: facetOptions(facets.mandants), set: (value: string) => { patch({ mandant: value }); } },
            { id: "tenant", label: "Locataire", value: filters.tenant, options: facetOptions(facets.tenants), set: (value: string) => { patch({ tenant: value }); } },
            { id: "property", label: "Bien ou adresse", value: filters.property, options: facetOptions(facets.properties), set: (value: string) => { patch({ property: value }); } },
          ];
          const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? group.value;
          const tabs = LEASE_VIEWS.filter((view) => !OPTIONAL_VIEWS.includes(view) || counts[view] > 0 || view === filters.view);

          return (
            <>
              <PageHeader
                Link={Link}
                breadcrumb={[{ label: "Gestion" }, { label: "Baux" }]}
                title="Baux"
                count={kpis.running.total}
                subtitle={kpis.running.total === 0 ? "Aucun bail en cours." : `${plural(kpis.running.total, "bail en cours", "baux en cours")}. Révisions, fins de bail et dettes au même endroit.`}
                actions={
                  <>
                    <ExportButton onExport={() => { void exportAll(); }} disabled={exporting} />
                    {canWrite ? (
                      <>
                        <Button asChild variant="secondary">
                          <Link href={tenantRequestsPaths.inspections}>États des lieux</Link>
                        </Button>
                        <Button asChild>
                          <Link href={bauxPaths.create}>
                            <Icon icon={FilePlus} />
                            Nouveau bail
                          </Link>
                        </Button>
                      </>
                    ) : null}
                  </>
                }
              />

              <NextNotice />

              <KpiGrid>
                <KpiCard icon={FilePen} label="Baux en cours" value={kpis.running.total} detail={runningDetail(kpis.running)} />
                <KpiCard
                  icon={TrendingUp}
                  label="Révisions de loyer à faire"
                  value={kpis.revisions.count}
                  detail={tenantsOfBrief(kpis.revisions.leases, `aucune dans les ${String(kpis.revisions.within_days)} jours`)}
                  {...(kpis.revisions.count > 0 ? { action: "Réviser", onSelect: () => { patch({ view: "to_revise" }); }, selected: filters.view === "to_revise" } : {})}
                />
                <KpiCard icon={CalendarClock} label={`Fins de bail sous ${String(kpis.ending.within_months)} mois`} value={kpis.ending.count} detail={tenantsOfBrief(kpis.ending.leases, "aucune échéance proche")} />
                <KpiCard icon={AlertCircle} label="Baux avec dette" value={kpis.debt.count} detail={`${roundedAmountText(kpis.debt.amount)} au total`} {...(kpis.debt.count > 0 ? { tone: "danger" as const } : {})} />
              </KpiGrid>

              <ListCard aria-label="Liste des baux">
                <ListTabs
                  label="Filtrer les baux"
                  value={filters.view}
                  onValueChange={(view) => { patch({ view: readLeaseFilters({ view }).view }); }}
                  tabs={tabs.map((view) => ({ value: view, label: VIEW_LABELS[view], count: counts[view] }))}
                  end={<SavedViews screen="baux" filters={filters} onApply={(saved) => { setFilters(readLeaseFilters(saved)); setPage(1); selection.clear(); }} />}
                >
                  <FilterBar summary={plural(meta.total, "bail", "baux")} end={<ColumnsMenu columns={LEASE_COLUMNS} visible={columns} onChange={setColumns} />}>
                    <ListSearch
                      label="Rechercher un bail"
                      placeholder="Référence, locataire, adresse…"
                      value={filters.q}
                      onChange={(q) => { patch({ q }); }}
                      fields={LEASE_SEARCH_FIELDS}
                      field={filters.searchIn}
                      onFieldChange={(searchIn) => { patch({ searchIn: readLeaseFilters({ searchIn }).searchIn }); }}
                    />
                    {groups.map((group) => (
                      <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                        <FilterOptions label={group.label} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                      </FilterButton>
                    ))}
                  </FilterBar>
                  <FilterTokens
                    tokens={groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: group.label, value: labelOf(group), onRemove: () => { group.set(""); } }))}
                    onClearAll={() => { patch({ letting: "", state: "", end: "", mandant: "", tenant: "", property: "" }); }}
                  />
                  <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                    <Button variant="nav" size="sm" onClick={() => { download(selected); }}>Exporter la sélection</Button>
                    {canWrite ? (
                      <Button variant="nav" size="sm" disabled={!selected.every(isRemovableDraft)} onClick={() => { actions.requestDelete(selected); }}>
                        Supprimer les brouillons
                      </Button>
                    ) : null}
                  </SelectionBar>
                  {list.data.length === 0 ? (
                    <EmptyState
                      icon={FileStack}
                      title="Aucun bail"
                      description={filters.q !== "" || groups.some((group) => group.value !== "") ? "Aucun bail ne correspond à ces filtres." : "Rien à afficher dans cette rubrique pour le moment."}
                    />
                  ) : (
                    <BauxApiTable rows={list.data} visible={columns} selection={selection} sort={filters} onSort={patch} itemsFor={actions.itemsFor} />
                  )}
                  <ListFooter
                    summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + list.data.length - 1)} sur ${String(meta.total)}`}
                    pageSize={filters.perPage}
                    onPageSizeChange={(size) => { patch({ perPage: readLeaseFilters({ perPage: size }).perPage }); }}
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
      </QueryState>
      {actions.dialogs}
    </>
  );
}
