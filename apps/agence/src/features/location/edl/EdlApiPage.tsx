"use client";

import { tenantRequestsPaths, useGestionNavigation, useNotify } from "@eguardimmo/gestion";
import { SavedViews } from "@eguardimmo/shell";
import { Alert, Button, ColumnsMenu, EmptyState, ExportButton, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, ListCard, ListFooter, ListSearch, ListTabs, PageHeader, SelectionBar, useSelection } from "@eguardimmo/ui";
import { ClipboardCheck, Plus } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { QueryState } from "@/components/ui/QueryState";
import { localToday, useDebounced } from "@/features/portefeuille/api/listState";
import { plural } from "@/features/portefeuille/labels";
import { agenceRoutes } from "@/espace/routes";
import { downloadCsv, toCsv } from "@/lib/csv";
import { formatDay } from "@/lib/dates";
import { names, unitLineText } from "../api/format";
import { useInspectionList, useLocation } from "../api/queries";
import type { InspectionList, InspectionRow } from "../api/schemas";
import { ChooseLeaseDialog } from "./ChooseLeaseDialog";
import { DEFAULT_INSPECTION_COLUMNS, EdlApiTable, INSPECTION_COLUMNS } from "./EdlApiTable";
import { DEFAULT_INSPECTION_FILTERS, INSPECTION_SEARCH_FIELDS, INSPECTION_VIEWS, inspectionQuery, periodChoices, readInspectionFilters } from "./edlFilters";
import type { InspectionFilters } from "./edlFilters";
import { KIND_TEXT, PERFORMER_TEXT, SIGNATURE_TEXT, performerText, publicationText } from "./edlView";

const EXPORT_PAGE_SIZE = 100;
const EXPORT_MAX_PAGES = 50;

const VIEW_LABELS: Record<InspectionFilters["view"], string> = { all: "Tous", signed: "Signés", unsigned: "Non signés" };

const KIND_OPTIONS = [
  { value: "entry", label: KIND_TEXT.entry },
  { value: "exit", label: KIND_TEXT.exit },
];

const PERFORMER_OPTIONS = [
  { value: "parties", label: PERFORMER_TEXT.parties },
  { value: "agent", label: PERFORMER_TEXT.agent },
  { value: "bailiff", label: PERFORMER_TEXT.bailiff },
];

const PUBLICATION_OPTIONS = [
  { value: "1", label: "Publiés au locataire" },
  { value: "0", label: "Brouillons" },
];

const TITLE = "États des lieux";
const BREADCRUMB = [{ label: "Gestion" }, { label: "Baux", href: agenceRoutes.baux }, { label: TITLE }];

export function EdlApiPage() {
  const { canWrite } = useLocation();
  if (!canWrite) {
    return (
      <>
        <PageHeader Link={Link} breadcrumb={BREADCRUMB} title={TITLE} />
        <Alert tone="info" title="Page indisponible pour votre rôle">
          Les états des lieux sont réservés au propriétaire, à l’administrateur et au gestionnaire de l’organisation.
        </Alert>
      </>
    );
  }
  return <EdlContent />;
}

function EdlContent() {
  const router = useRouter();
  const notify = useNotify();
  const { search: params } = useGestionNavigation();
  const leaseId = params.get("bail");
  const { source } = useLocation();
  const [filters, setFilters] = useState<InspectionFilters>(DEFAULT_INSPECTION_FILTERS);
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(DEFAULT_INSPECTION_COLUMNS);
  const [exporting, setExporting] = useState(false);
  const [choosing, setChoosing] = useState(false);
  const search = useDebounced(filters.q);
  const todayIso = localToday();
  const query = useInspectionList(inspectionQuery(filters, search, page, todayIso, leaseId));
  const selection = useSelection(query.data?.data.map((row) => row.id) ?? []);

  const patch = (changes: Partial<InspectionFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const download = (rows: readonly InspectionRow[]) => {
    downloadCsv(
      "etats-des-lieux.csv",
      toCsv(
        ["Bien", "Locataire", "Bail", "Type", "Date", "Réalisé par", "Signataires", "État", "Publication"],
        rows.map((row) => [unitLineText(row.unit), names(row.tenants), row.lease.reference, KIND_TEXT[row.kind], formatDay(row.performed_on), performerText(row), String(row.signatories), SIGNATURE_TEXT[row.state].label, publicationText(row)]),
      ),
    );
    notify({ title: "Export prêt", description: `${plural(rows.length, "état des lieux exporté", "états des lieux exportés")} dans etats-des-lieux.csv.` });
  };

  const exportAll = async () => {
    if (source === null) return;
    setExporting(true);
    try {
      const rows: InspectionRow[] = [];
      for (let index = 1; index <= EXPORT_MAX_PAGES; index += 1) {
        const result = await source.inspections({ ...inspectionQuery(filters, filters.q, index, todayIso, leaseId), per_page: EXPORT_PAGE_SIZE });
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

  const create = () => {
    if (leaseId === null) setChoosing(true);
    else router.push(tenantRequestsPaths.inspectionNew(leaseId));
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={BREADCRUMB}
        title={TITLE}
        count={query.data?.counts.all}
        subtitle="États des lieux d’entrée et de sortie, avec leurs signatures."
        actions={
          <>
            <ExportButton onExport={() => { void exportAll(); }} disabled={exporting || query.data === undefined} />
            <Button onClick={create}>
              <Icon icon={Plus} />
              Nouvel état des lieux
            </Button>
          </>
        }
      />
      <QueryState query={query} label="La liste des états des lieux">
        {(list) => {
          const { counts, meta, facets } = list;
          const selected = list.data.filter((row) => selection.isSelected(row.id));
          const first = meta.total === 0 ? 0 : (meta.page - 1) * meta.per_page + 1;
          const facetOptions = (items: InspectionList["facets"]["properties"]) => items.map((item) => ({ value: item.id, label: item.label }));
          const groups = [
            { id: "kind", label: "Type", value: filters.kind, options: KIND_OPTIONS, set: (value: string) => { patch({ kind: readInspectionFilters({ kind: value }).kind }); } },
            { id: "period", label: "Date", value: filters.period, options: periodChoices(todayIso), set: (value: string) => { patch({ period: readInspectionFilters({ period: value }).period }); } },
            { id: "performedBy", label: "Réalisé par", value: filters.performedBy, options: PERFORMER_OPTIONS, set: (value: string) => { patch({ performedBy: readInspectionFilters({ performedBy: value }).performedBy }); } },
            { id: "property", label: "Bien ou adresse", value: filters.property, options: facetOptions(facets.properties), set: (value: string) => { patch({ property: value }); } },
            { id: "published", label: "Plus de filtres", value: filters.published, options: PUBLICATION_OPTIONS, set: (value: string) => { patch({ published: readInspectionFilters({ published: value }).published }); } },
          ];
          const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? group.value;
          const tokenLabel = (group: (typeof groups)[number]) => (group.id === "published" ? "Publication" : group.label);
          const tokens = [
            ...groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: tokenLabel(group), value: labelOf(group), onRemove: () => { group.set(""); } })),
            ...(leaseId === null ? [] : [{ id: "bail", label: "Bail", value: list.data[0]?.lease.reference ?? "sélectionné", onRemove: () => { router.push(tenantRequestsPaths.inspections); } }]),
          ];

          return (
            <ListCard aria-label="Liste des états des lieux">
              <ListTabs
                label="Filtrer les états des lieux par signature"
                value={filters.view}
                onValueChange={(view) => { patch({ view: readInspectionFilters({ view }).view }); }}
                tabs={INSPECTION_VIEWS.map((view) => ({ value: view, label: VIEW_LABELS[view], count: counts[view] }))}
                end={<SavedViews screen="etats-des-lieux" filters={filters} onApply={(saved) => { setFilters(readInspectionFilters(saved)); setPage(1); selection.clear(); }} />}
              >
                <FilterBar summary={plural(meta.total, "résultat", "résultats")} end={<ColumnsMenu columns={INSPECTION_COLUMNS} visible={columns} onChange={setColumns} />}>
                  <ListSearch
                    label="Rechercher un état des lieux"
                    placeholder="Bien, locataire…"
                    value={filters.q}
                    onChange={(q) => { patch({ q }); }}
                    fields={INSPECTION_SEARCH_FIELDS}
                    field={filters.searchIn}
                    onFieldChange={(searchIn) => { patch({ searchIn: readInspectionFilters({ searchIn }).searchIn }); }}
                  />
                  {groups.map((group) => (
                    <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                      <FilterOptions label={tokenLabel(group)} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                    </FilterButton>
                  ))}
                </FilterBar>
                <FilterTokens tokens={tokens} onClearAll={() => { patch({ kind: "", period: "", performedBy: "", property: "", published: "" }); if (leaseId !== null) router.push(tenantRequestsPaths.inspections); }} />
                <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                  <Button variant="nav" size="sm" onClick={() => { download(selected); }}>Exporter la sélection</Button>
                </SelectionBar>
                {list.data.length === 0 ? (
                  <EmptyState
                    icon={ClipboardCheck}
                    title="Aucun état des lieux"
                    description={tokens.length > 0 || filters.q !== "" || filters.view !== "all" ? "Aucun état des lieux ne correspond à ces filtres." : "Créez un état des lieux d’entrée ou de sortie depuis un bail."}
                  />
                ) : (
                  <EdlApiTable rows={list.data} visible={columns} selection={selection} sort={filters} onSort={patch} />
                )}
                <ListFooter
                  summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + list.data.length - 1)} sur ${String(meta.total)}`}
                  pageSize={filters.perPage}
                  onPageSizeChange={(size) => { patch({ perPage: readInspectionFilters({ perPage: size }).perPage }); }}
                  page={meta.page}
                  hasPrevious={meta.page > 1}
                  hasNext={meta.page < meta.last_page}
                  onPrevious={() => { setPage(meta.page - 1); selection.clear(); }}
                  onNext={() => { setPage(meta.page + 1); selection.clear(); }}
                />
              </ListTabs>
            </ListCard>
          );
        }}
      </QueryState>
      {choosing ? <ChooseLeaseDialog onClose={() => { setChoosing(false); }} /> : null}
    </>
  );
}
