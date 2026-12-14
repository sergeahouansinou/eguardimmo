"use client";

import { SavedViews } from "@eguardimmo/shell";
import {
  Button,
  ColumnsMenu,
  EmptyState,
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
  useToast,
} from "@eguardimmo/ui";
import { Building2, Download, Euro, Plus, RefreshCw, Users, Wallet } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { QueryState } from "@/components/ui/QueryState";
import { agenceRoutes } from "@/espace/routes";
import { downloadCsv, toCsv } from "@/lib/csv";
import { formatDay, formatDayMonth } from "@/lib/dates";
import { expiryChoices, localToday, useDebounced } from "../api/listState";
import { MANDANT_STATE_TEXT, MANDANT_TYPE_TEXT, MANDATE_STATE_TEXT, amountText, dayText, mandantLegalText, roundedAmountText, unitCountText } from "../api/reportingFormat";
import { useMandantList, useReporting } from "../api/reportingQueries";
import { mandateStateSchema } from "../api/reportingSchemas";
import type { MandantList, MandantListRow } from "../api/reportingSchemas";
import { plural } from "../labels";
import { MANDANT_COLUMNS, MandantsApiTable } from "./MandantsApiTable";
import { DEFAULT_MANDANT_FILTERS, MANDANT_SEARCH_FIELDS, mandantQuery, readMandantFilters } from "./mandantsFilters";
import type { MandantFilters } from "./mandantsFilters";

const EXPORT_PAGE_SIZE = 100;
const EXPORT_MAX_PAGES = 50;

function byTypeText(byType: MandantList["kpis"]["mandants"]["by_type"]): string {
  const parts = [
    byType.individual > 0 ? plural(byType.individual, "particulier", "particuliers") : null,
    byType.civil_company > 0 ? plural(byType.civil_company, "société civile", "sociétés civiles") : null,
    byType.joint_ownership > 0 ? plural(byType.joint_ownership, "indivision", "indivisions") : null,
    byType.company > 0 ? plural(byType.company, "société", "sociétés") : null,
  ].filter((part) => part !== null);
  return parts.join(", ") || "aucun mandant";
}

export function MandantsApiPage() {
  const router = useRouter();
  const toast = useToast();
  const { source, canWrite } = useReporting();
  const [filters, setFilters] = useState<MandantFilters>(DEFAULT_MANDANT_FILTERS);
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(() => MANDANT_COLUMNS.map((column) => column.value));
  const [exporting, setExporting] = useState(false);
  const search = useDebounced(filters.q);
  const todayIso = localToday();
  const query = useMandantList(mandantQuery(filters, search, page, todayIso));
  const selection = useSelection(query.data?.data.map((row) => row.mandant.id) ?? []);

  const patch = (changes: Partial<MandantFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const exportCsv = async () => {
    if (source === null) return;
    setExporting(true);
    try {
      const rows: MandantListRow[] = [];
      for (let index = 1; index <= EXPORT_MAX_PAGES; index += 1) {
        const result = await source.mandants({ ...mandantQuery(filters, filters.q, index, todayIso), per_page: EXPORT_PAGE_SIZE });
        rows.push(...result.data);
        if (index >= result.meta.last_page) break;
      }
      downloadCsv(
        "mandants.csv",
        toCsv(
          ["Mandant", "Type", "Mandat", "Biens", "Loyers appelés", "À reverser", "Fin du mandat", "État"],
          rows.map((row) => [
            row.mandant.display_name,
            mandantLegalText(row.mandant),
            row.mandate.reference,
            String(row.unit_count),
            amountText(row.monthly_rent),
            row.payable === null ? "" : amountText(row.payable),
            row.mandate.end_date === null ? "" : formatDay(row.mandate.end_date),
            MANDANT_STATE_TEXT[row.state].label,
          ]),
        ),
      );
    } catch (error: unknown) {
      toast.show({ title: "Export impossible", description: error instanceof Error ? error.message : "Réessayez dans un instant." });
    } finally {
      setExporting(false);
    }
  };

  return (
    <QueryState query={query} label="La liste des mandants">
      {(list) => {
        const { kpis, counts, meta, facets } = list;
        const expiry = expiryChoices(todayIso);
        const groups = [
          { id: "type", label: "Type de mandant", value: filters.type, options: facets.types.map((type) => ({ value: type, label: MANDANT_TYPE_TEXT[type] })), set: (value: string) => { patch({ type: readMandantFilters({ type: value }).type }); } },
          { id: "state", label: "Statut du mandat", value: filters.mandateState, options: mandateStateSchema.options.map((state) => ({ value: state, label: MANDATE_STATE_TEXT[state].label })), set: (value: string) => { patch({ mandateState: readMandantFilters({ mandateState: value }).mandateState }); } },
          { id: "expiry", label: "Fin du mandat", value: filters.expiry, options: expiry, set: (value: string) => { patch({ expiry: readMandantFilters({ expiry: value }).expiry }); } },
          { id: "city", label: "Ville des biens", value: filters.city, options: facets.cities.map((city) => ({ value: city, label: city })), set: (value: string) => { patch({ city: value }); } },
          { id: "debt", label: "Avec dette locataire", value: filters.debt, options: [{ value: "1", label: "Oui" }, { value: "0", label: "Non" }], set: (value: string) => { patch({ debt: readMandantFilters({ debt: value }).debt }); } },
        ];
        const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? group.value;
        const selected = list.data.filter((row) => selection.isSelected(row.mandant.id));
        const currency = kpis.monthly_rent.amount.currency;
        const sum = (pick: (row: MandantListRow) => number) => amountText({ amount: selected.reduce((total, row) => total + pick(row), 0), currency });
        const first = meta.total === 0 ? 0 : (meta.page - 1) * meta.per_page + 1;
        const payable = kpis.payable.amount;

        return (
          <>
            <PageHeader
              Link={Link}
              breadcrumb={[{ label: "Gestion" }, { label: "Mandants" }]}
              title="Mandants"
              count={counts.all}
              subtitle="Les propriétaires qui vous confient leurs biens, avec leurs lots et ce qui leur revient."
              actions={
                <>
                  <Button variant="secondary" loading={exporting} onClick={() => { void exportCsv(); }}>
                    <Icon icon={Download} />
                    Exporter
                  </Button>
                  {canWrite ? (
                    <Button asChild>
                      <Link href={agenceRoutes.mandantNew}>
                        <Icon icon={Plus} />
                        Nouveau mandant
                      </Link>
                    </Button>
                  ) : null}
                </>
              }
            />

            <KpiGrid>
              <KpiCard icon={Users} label="Mandants" value={kpis.mandants.total} detail={byTypeText(kpis.mandants.by_type)} />
              <KpiCard icon={Euro} label="Loyers appelés" value={roundedAmountText(kpis.monthly_rent.amount)} detail={`par mois, ${unitCountText(kpis.monthly_rent.unit_count)}`} />
              <KpiCard
                icon={Wallet}
                label="À reverser"
                value={payable === null ? "Non disponible" : roundedAmountText(payable)}
                detail={payable === null ? "les fonds des mandants ne sont pas activés" : kpis.payable.next_payout_on === null ? "aucun virement prévu" : `virements prévus le ${formatDayMonth(kpis.payable.next_payout_on)}`}
                {...(canWrite && payable !== null && payable.amount > 0 ? { action: "Préparer les virements", onSelect: () => { router.push(agenceRoutes.reversementLot); } } : {})}
              />
              <KpiCard
                icon={RefreshCw}
                label="Mandats à renouveler"
                value={kpis.renewals.count}
                detail={kpis.renewals.before === null ? "aucune échéance proche" : `avant le ${dayText(kpis.renewals.before)}`}
                {...(kpis.renewals.count > 0 ? { action: "Voir", onSelect: () => { patch({ view: "renewal" }); }, selected: filters.view === "renewal" } : {})}
              />
            </KpiGrid>

            <ListCard aria-label="Liste">
              <ListTabs
                label="Segments de mandants"
                value={filters.view}
                onValueChange={(view) => { patch({ view: readMandantFilters({ view }).view }); }}
                tabs={[
                  { value: "all", label: "Tous", count: counts.all },
                  { value: "active", label: "Actifs", count: counts.active },
                  { value: "renewal", label: "À renouveler", count: counts.renewal },
                  { value: "no_iban", label: "Sans IBAN", count: counts.no_iban },
                  { value: "archived", label: "Archivés", count: counts.archived },
                ]}
                end={<SavedViews screen="mandants" filters={filters} onApply={(saved) => { setFilters(readMandantFilters(saved)); setPage(1); }} />}
              >
                <FilterBar summary={plural(meta.total, "mandant", "mandants")} end={<ColumnsMenu columns={MANDANT_COLUMNS} visible={columns} onChange={setColumns} />}>
                  <ListSearch
                    label="Rechercher un mandant"
                    placeholder="Nom, société, e-mail, IBAN…"
                    value={filters.q}
                    onChange={(q) => { patch({ q }); }}
                    fields={MANDANT_SEARCH_FIELDS}
                    field={filters.searchIn}
                    onFieldChange={(searchIn) => { patch({ searchIn: readMandantFilters({ searchIn }).searchIn }); }}
                  />
                  {groups.map((group) => (
                    <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                      <FilterOptions label={group.label} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                    </FilterButton>
                  ))}
                </FilterBar>
                <FilterTokens
                  tokens={groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: group.label, value: labelOf(group), onRemove: () => { group.set(""); } }))}
                  onClearAll={() => { patch({ type: "", mandateState: "", expiry: "", city: "", debt: "" }); }}
                />
                <SelectionBar count={selection.selectedIds.length} onClear={selection.clear} summary={`Loyers appelés ${sum((row) => row.monthly_rent.amount)} · À reverser ${sum((row) => row.payable?.amount ?? 0)}`} />
                {list.data.length === 0 ? (
                  <EmptyState icon={Building2} title="Aucun mandant ne correspond" description="Modifiez la recherche ou retirez un filtre." />
                ) : (
                  <MandantsApiTable rows={list.data} visible={columns} selection={selection} sort={filters} onSort={patch} canWrite={canWrite} />
                )}
                <ListFooter
                  summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + list.data.length - 1)} sur ${String(meta.total)}`}
                  pageSize={filters.perPage}
                  onPageSizeChange={(size) => { patch({ perPage: readMandantFilters({ perPage: size }).perPage }); }}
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
  );
}
