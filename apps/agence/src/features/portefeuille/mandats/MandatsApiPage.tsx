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
} from "@eguardimmo/ui";
import { Ban, Download, Eye, FileText, Percent, Plus, RefreshCw } from "lucide-react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useState } from "react";
import { QueryState } from "@/components/ui/QueryState";
import { agenceRoutes, mandatHref, mandatTerminationHref } from "@/espace/routes";
import { downloadCsv, toCsv } from "@/lib/csv";
import { matchesQuery } from "@/lib/text";
import { expiryChoices, localToday, useDebounced } from "../api/listState";
import { MANDATE_STATE_TEXT, dayText, feeLabel, mandantLegalText, unitCountText } from "../api/reportingFormat";
import { useMandateList, useReporting } from "../api/reportingQueries";
import { mandateStateSchema } from "../api/reportingSchemas";
import type { MandateList } from "../api/reportingSchemas";
import { MANDAT_STATE_PILLS, feeText, plural } from "../labels";
import { usePortefeuille } from "../queries";
import { isOperational, mandatState } from "../selectors";
import type { Portefeuille } from "../selectors";
import { MandatMenu } from "./MandatMenu";
import { MANDATE_COLUMNS, MandatsApiTable } from "./MandatsApiTable";
import type { MandateLine } from "./MandatsApiTable";
import { MANDATE_SEARCH_FIELDS, VIEW_OF_SEGMENT, isListView, mandateQuery, readMandateFilters } from "./mandatsFilters";
import type { MandateFilters } from "./mandatsFilters";
import { RenewMandatDialog } from "./RenewMandatDialog";

const toLine = (row: MandateList["data"][number], endRequest: boolean): MandateLine => ({
  id: row.id,
  reference: row.reference,
  mandant: { id: row.mandant.id, name: row.mandant.display_name, legal: mandantLegalText(row.mandant) },
  units: row.unit_count,
  fee: feeLabel(row.fee),
  payoutDay: row.payout_day,
  endDate: row.end_date,
  pill: MANDATE_STATE_TEXT[row.state],
  endRequest,
});

function currentLines(index: Portefeuille, view: "requests" | "archived"): MandateLine[] {
  return index.data.mandats
    .filter((mandat) => (view === "archived" ? mandat.archived === true : mandat.archived !== true && mandat.hasEndRequest === true))
    .map((mandat) => {
      const mandant = index.mandant(mandat.mandantId);
      return {
        id: mandat.id,
        reference: mandat.number,
        mandant: mandant ? { id: mandant.id, name: mandant.name, legal: mandant.legal } : null,
        units: index.lotCount(mandat),
        fee: feeText(mandat, false),
        payoutDay: mandat.termsMissing === true ? null : mandat.payoutDay,
        endDate: mandat.endIso,
        pill: MANDAT_STATE_PILLS[mandatState(mandat, index.data.todayIso)],
        endRequest: mandat.hasEndRequest === true,
      };
    });
}

export function MandatsApiPage() {
  const portefeuille = usePortefeuille();
  return (
    <QueryState query={portefeuille} label="La liste des mandats">
      {(index) => <Mandats index={index} />}
    </QueryState>
  );
}

function Mandats({ index }: { index: Portefeuille }) {
  const params = useSearchParams();
  const { canWrite } = useReporting();
  const [filters, setFilters] = useState<MandateFilters>(() => readMandateFilters({ view: VIEW_OF_SEGMENT[params.get("etat") ?? ""] ?? "active" }));
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(() => MANDATE_COLUMNS.map((column) => column.value));
  const [renewing, setRenewing] = useState<string>();
  const search = useDebounced(filters.q);
  const todayIso = localToday();
  const query = useMandateList(mandateQuery(filters, search, page, todayIso));
  const listView = isListView(filters.view);

  const requests = currentLines(index, "requests");
  const archived = currentLines(index, "archived");
  const lines: MandateLine[] =
    filters.view === "requests" || filters.view === "archived"
      ? (filters.view === "requests" ? requests : archived).filter((line) => matchesQuery(filters.q, line.reference, line.mandant?.name ?? "", line.mandant?.legal ?? ""))
      : (query.data?.data.map((row) => toLine(row, index.mandat(row.id)?.hasEndRequest === true)) ?? []);
  const selection = useSelection(lines.map((line) => line.id));

  const patch = (changes: Partial<MandateFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const exportCsv = () => {
    downloadCsv(
      "mandats.csv",
      toCsv(
        ["Numéro", "Mandant", "Biens", "Honoraires", "Jour de reversement", "Échéance", "État"],
        lines
          .filter((line) => selection.selectedIds.length === 0 || selection.isSelected(line.id))
          .map((line) => [line.reference, line.mandant?.name ?? "", String(line.units), line.fee, line.payoutDay === null ? "" : String(line.payoutDay), dayText(line.endDate), line.pill.label]),
      ),
    );
  };

  const renderMenu = (line: MandateLine) => {
    const mandat = index.mandat(line.id);
    if (!mandat) return null;
    const state = mandatState(mandat, index.data.todayIso);
    return (
      <MandatMenu
        mandat={mandat}
        state={state}
        todayIso={index.data.todayIso}
        label={`Actions pour le mandat ${line.reference}`}
        items={[
          { id: "voir", label: "Voir le mandat", icon: Eye, href: mandatHref(line.id) },
          ...(canWrite && state === "a_renouveler" ? [{ id: "renouveler", label: "Renouveler", icon: RefreshCw, onSelect: () => { setRenewing(line.id); } }] : []),
          ...(canWrite && isOperational(state) && state !== "resilie" && state !== "suspendu"
            ? [{ id: "fin", label: "Mettre fin au mandat", icon: Ban, href: mandatTerminationHref(line.id), tone: "danger" as const, separatorBefore: true }]
            : []),
        ]}
      />
    );
  };

  return (
    <QueryState query={query} label="La liste des mandats">
      {(list) => {
        const { kpis, counts, meta, facets } = list;
        const groups = [
          { id: "state", label: "Statut", value: filters.state, options: mandateStateSchema.options.map((state) => ({ value: state, label: MANDATE_STATE_TEXT[state].label })), set: (value: string) => { patch({ state: readMandateFilters({ state: value }).state }); } },
          { id: "mandant", label: "Mandant", value: filters.mandant, options: facets.mandants.map((item) => ({ value: item.id, label: item.label })), set: (value: string) => { patch({ mandant: readMandateFilters({ mandant: value }).mandant }); } },
          { id: "expiry", label: "Échéance", value: filters.expiry, options: expiryChoices(todayIso), set: (value: string) => { patch({ expiry: readMandateFilters({ expiry: value }).expiry }); } },
          { id: "fee", label: "Honoraires", value: filters.feeKind, options: [{ value: "percentage", label: "Pourcentage" }, { value: "flat", label: "Forfait" }], set: (value: string) => { patch({ feeKind: readMandateFilters({ feeKind: value }).feeKind }); } },
          { id: "city", label: "Ville du bien", value: filters.city, options: facets.cities.map((city) => ({ value: city, label: city })), set: (value: string) => { patch({ city: value }); } },
        ];
        const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? group.value;
        const total = listView ? meta.total : lines.length;
        const first = total === 0 ? 0 : listView ? (meta.page - 1) * meta.per_page + 1 : 1;
        const selectedUnits = lines.filter((line) => selection.isSelected(line.id)).reduce((sum, line) => sum + line.units, 0);

        return (
          <>
            <PageHeader
              Link={Link}
              breadcrumb={[{ label: "Gestion" }, { label: "Mandats" }]}
              title="Mandats"
              subtitle="Un mandat par mandant : biens confiés, honoraires, jour de reversement et échéance."
              actions={
                <>
                  <Button variant="secondary" onClick={exportCsv}>
                    <Icon icon={Download} />
                    Exporter
                  </Button>
                  {canWrite ? (
                    <Button asChild>
                      <Link href={agenceRoutes.mandatNew}>
                        <Icon icon={Plus} />
                        Nouveau mandat
                      </Link>
                    </Button>
                  ) : null}
                </>
              }
            />

            <KpiGrid>
              <KpiCard icon={FileText} label="Mandats actifs" value={kpis.active.count} detail={plural(kpis.active.unit_count, "lot couvert", "lots couverts")} />
              <KpiCard
                icon={Percent}
                label="Honoraires"
                value={kpis.active.count === 0 ? "—" : kpis.fee.uniform && kpis.fee.value ? feeLabel(kpis.fee.value) : "Variables"}
                detail={kpis.active.count === 0 ? "aucun mandat en cours" : kpis.fee.uniform ? "taux identique sur tous les mandats" : "selon le mandat"}
              />
              <KpiCard icon={RefreshCw} label="À renouveler" value={kpis.renewals.count} detail={kpis.renewals.items.map((item) => item.reference).join(" et ") || "aucune échéance proche"} />
            </KpiGrid>

            <ListCard aria-label="Liste des mandats">
              <ListTabs
                label="Segments de mandats"
                value={filters.view}
                onValueChange={(view) => { patch({ view: readMandateFilters({ view }).view }); }}
                tabs={[
                  { value: "active", label: "Actifs", count: counts.active },
                  { value: "renewal", label: "À renouveler", count: counts.renewal },
                  { value: "ended", label: "Terminés", count: counts.ended },
                  ...(counts.draft > 0 || filters.view === "draft" ? [{ value: "draft", label: "Brouillons", count: counts.draft }] : []),
                  { value: "requests", label: "Demandes de fin de mandat", count: requests.length },
                  { value: "archived", label: "Archivés", count: archived.length },
                ]}
                end={<SavedViews screen="mandats" filters={filters} onApply={(saved) => { setFilters(readMandateFilters(saved)); setPage(1); }} />}
              >
                <FilterBar summary={plural(total, "mandat", "mandats")} end={<ColumnsMenu columns={MANDATE_COLUMNS} visible={columns} onChange={setColumns} />}>
                  <ListSearch
                    label="Rechercher un mandat"
                    placeholder="Numéro, mandant, adresse du bien…"
                    value={filters.q}
                    onChange={(q) => { patch({ q }); }}
                    {...(listView ? { fields: MANDATE_SEARCH_FIELDS, field: filters.searchIn, onFieldChange: (searchIn: string) => { patch({ searchIn: readMandateFilters({ searchIn }).searchIn }); } } : {})}
                  />
                  {listView
                    ? groups.map((group) => (
                        <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                          <FilterOptions label={group.label} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                        </FilterButton>
                      ))
                    : null}
                </FilterBar>
                {listView ? (
                  <FilterTokens
                    tokens={groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: group.label, value: labelOf(group), onRemove: () => { group.set(""); } }))}
                    onClearAll={() => { patch({ state: "", mandant: "", expiry: "", feeKind: "", city: "" }); }}
                  />
                ) : null}
                <SelectionBar count={selection.selectedIds.length} onClear={selection.clear} summary={unitCountText(selectedUnits)} />
                {lines.length === 0 ? (
                  <EmptyState icon={FileText} title="Aucun mandat ne correspond" description="Modifiez la recherche, un filtre ou le segment." />
                ) : (
                  <MandatsApiTable rows={lines} visible={columns} selection={selection} {...(listView ? { sort: filters } : {})} onSort={patch} renderMenu={renderMenu} />
                )}
                <ListFooter
                  summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + lines.length - 1)} sur ${String(total)}`}
                  {...(listView ? { pageSize: filters.perPage, onPageSizeChange: (size: number) => { patch({ perPage: readMandateFilters({ perPage: size }).perPage }); }, page: meta.page } : {})}
                  hasPrevious={listView && meta.page > 1}
                  hasNext={listView && meta.page < meta.last_page}
                  onPrevious={() => { setPage(meta.page - 1); selection.clear(); }}
                  onNext={() => { setPage(meta.page + 1); selection.clear(); }}
                />
              </ListTabs>
            </ListCard>

            <RenewMandatDialog mandat={renewing ? index.mandat(renewing) : undefined} onOpenChange={(open) => { if (!open) setRenewing(undefined); }} />
          </>
        );
      }}
    </QueryState>
  );
}
