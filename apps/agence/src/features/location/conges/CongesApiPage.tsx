"use client";

import { SavedViews } from "@eguardimmo/shell";
import { AcknowledgeDialog, isLate, tenantRequestsPaths, useGestionNavigation, useNoticeRequest, useNoticeRequests, useNotify } from "@eguardimmo/gestion";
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
import { CalendarCheck, ClipboardList, LogOut, Megaphone, Plus } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { QueryState } from "@/components/ui/QueryState";
import { localToday, useDebounced } from "@/features/portefeuille/api/listState";
import { dayText } from "@/features/portefeuille/api/reportingFormat";
import { plural } from "@/features/portefeuille/labels";
import { agenceRoutes } from "@/espace/routes";
import { downloadCsv, toCsv } from "@/lib/csv";
import { formatDay } from "@/lib/dates";
import { names, unitLineText } from "../api/format";
import { useLocation, useNoticeList, useRefreshLocation } from "../api/queries";
import type { NoticeList, NoticeRow } from "../api/schemas";
import { ArchivedRequests } from "./ArchivedRequests";
import { CongesApiTable, DEFAULT_NOTICE_COLUMNS, NOTICE_COLUMNS } from "./CongesApiTable";
import { DEFAULT_NOTICE_FILTERS, NOTICE_SEARCH_FIELDS, NOTICE_VIEWS, departureChoices, noticeQuery, readNoticeFilters } from "./congesFilters";
import type { NoticeFilters } from "./congesFilters";
import { NOTICE_STATE_TEXT, durationText, inspectionText } from "./congesView";
import { RecordNoticeDialog } from "./RecordNoticeDialog";

const EXPORT_PAGE_SIZE = 100;
const EXPORT_MAX_PAGES = 50;

const VIEW_LABELS: Record<NoticeFilters["view"], string> = { current: "En cours", to_validate: "À valider", done: "Terminés" };

const STATUS_OPTIONS = [
  { value: "current", label: "Préavis en cours" },
  { value: "to_validate", label: "À valider" },
  { value: "done", label: "Terminés" },
  { value: "withdrawn", label: "Retirées par le locataire" },
  { value: "closed", label: "Demandes clôturées" },
];

const TITLE = "Demandes de congé";
const BREADCRUMB = [{ label: "Gestion" }, { label: "Baux", href: agenceRoutes.baux }, { label: TITLE }];

export function CongesApiPage() {
  const { canWrite } = useLocation();
  if (!canWrite) {
    return (
      <>
        <PageHeader Link={Link} breadcrumb={BREADCRUMB} title={TITLE} />
        <Alert tone="info" title="Page indisponible pour votre rôle">
          Les demandes de congé des locataires sont réservées au propriétaire, à l’administrateur et au gestionnaire de l’organisation.
        </Alert>
      </>
    );
  }
  return <CongesContent />;
}

function Acknowledge({ requestId, onClose }: { requestId: string; onClose: () => void }) {
  const query = useNoticeRequest(requestId);
  const notify = useNotify();
  if (query.isError) {
    return (
      <Alert tone="danger" title="La demande n’a pas pu être chargée">
        <Button variant="secondary" size="sm" onClick={() => { notify({ title: "Accusé non enregistré", description: "Réessayez dans un instant." }); onClose(); }}>Fermer</Button>
      </Alert>
    );
  }
  return query.data === undefined ? null : <AcknowledgeDialog notice={query.data} open onClose={onClose} />;
}

function LateAlert({ count }: { count: number }) {
  if (count === 0) return null;
  return (
    <Alert tone="warning" title={`${plural(count, "demande", "demandes")} sans accusé de réception dans le délai`}>
      Le locataire a été prévenu et l’écran lui propose d’envoyer sa lettre en recommandé.{" "}
      <Link href={tenantRequestsPaths.notices} className="text-action-on-subtle underline underline-offset-2">Traiter les demandes</Link>
    </Alert>
  );
}

function CongesContent() {
  const router = useRouter();
  const notify = useNotify();
  const { search: params } = useGestionNavigation();
  const leaseId = params.get("bail");
  const { source } = useLocation();
  const refresh = useRefreshLocation();
  const [filters, setFilters] = useState<NoticeFilters>(DEFAULT_NOTICE_FILTERS);
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState(DEFAULT_NOTICE_COLUMNS);
  const [exporting, setExporting] = useState(false);
  const [recording, setRecording] = useState(false);
  const [acknowledging, setAcknowledging] = useState<string | null>(null);
  const search = useDebounced(filters.q);
  const todayIso = localToday();
  const query = useNoticeList(noticeQuery(filters, search, page, todayIso, leaseId));
  const waiting = useNoticeRequests({ cursor: null, status: "submitted", leaseId });
  const lateIds = new Set((waiting.data?.items ?? []).filter(isLate).map((notice) => notice.id));
  const selection = useSelection(query.data?.data.map((row) => row.id) ?? []);

  const patch = (changes: Partial<NoticeFilters>) => {
    setFilters((current) => ({ ...current, ...changes }));
    setPage(1);
    selection.clear();
  };

  const download = (rows: readonly NoticeRow[]) => {
    downloadCsv(
      "conges.csv",
      toCsv(
        ["Locataire", "Bien", "Bail", "Reçu le", "Préavis", "Départ", "État des lieux", "État"],
        rows.map((row) => [names(row.tenants), unitLineText(row.unit), row.lease.reference, formatDay(row.received_on), durationText(row), dayText(row.departure_on), inspectionText(row, todayIso), NOTICE_STATE_TEXT[row.state].label]),
      ),
    );
    notify({ title: "Export prêt", description: `${plural(rows.length, "congé exporté", "congés exportés")} dans conges.csv.` });
  };

  const exportAll = async () => {
    if (source === null) return;
    setExporting(true);
    try {
      const rows: NoticeRow[] = [];
      for (let index = 1; index <= EXPORT_MAX_PAGES; index += 1) {
        const result = await source.notices({ ...noticeQuery(filters, filters.q, index, todayIso, leaseId), per_page: EXPORT_PAGE_SIZE });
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

  const chooseStatus = (value: string) => {
    if (value === "withdrawn" || value === "closed") patch({ requests: value });
    else patch({ view: readNoticeFilters({ view: value }).view, requests: "" });
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={BREADCRUMB}
        title={TITLE}
        count={query.data?.counts.current}
        subtitle="Les congés donnés par les locataires, avec la date de départ et l’état des lieux de sortie."
        actions={
          <>
            <ExportButton onExport={() => { void exportAll(); }} disabled={exporting || query.data === undefined} />
            <Button onClick={() => { setRecording(true); }}>
              <Icon icon={Plus} />
              Enregistrer un congé
            </Button>
          </>
        }
      />
      <LateAlert count={lateIds.size} />
      <QueryState query={query} label="La liste des congés">
        {(list) => {
          const { kpis, counts, meta, facets } = list;
          const selected = list.data.filter((row) => selection.isSelected(row.id));
          const first = meta.total === 0 ? 0 : (meta.page - 1) * meta.per_page + 1;
          const facetOptions = (items: NoticeList["facets"]["mandants"]) => items.map((item) => ({ value: item.id, label: item.label }));
          const status = filters.requests === "" ? filters.view : filters.requests;
          const groups = [
            { id: "departure", label: "Date de départ", value: filters.departure, options: departureChoices(todayIso), set: (value: string) => { patch({ departure: readNoticeFilters({ departure: value }).departure }); } },
            { id: "status", label: "Statut", value: status === "current" ? "" : status, options: STATUS_OPTIONS, set: (value: string) => { chooseStatus(value === "" ? "current" : value); } },
            { id: "mandant", label: "Mandant", value: filters.mandant, options: facetOptions(facets.mandants), set: (value: string) => { patch({ mandant: value }); } },
            { id: "property", label: "Plus de filtres", value: filters.property, options: facetOptions(facets.properties), set: (value: string) => { patch({ property: value }); } },
          ];
          const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? group.value;
          const tokenLabel = (group: (typeof groups)[number]) => (group.id === "property" ? "Immeuble" : group.label);
          const tokens = [
            ...groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: tokenLabel(group), value: labelOf(group), onRemove: () => { group.set(""); } })),
            ...(leaseId === null ? [] : [{ id: "bail", label: "Bail", value: list.data[0]?.lease.reference ?? "sélectionné", onRemove: () => { router.push(agenceRoutes.conges); } }]),
          ];

          return (
            <>
              <KpiGrid>
                <KpiCard icon={LogOut} label="En cours" value={kpis.current.count} detail={kpis.current.last_departure_on === null ? "aucun départ prévu" : `départs avant le ${formatDay(kpis.current.last_departure_on)}`} />
                <KpiCard
                  icon={CalendarCheck}
                  label="À valider"
                  value={kpis.to_validate.count}
                  detail={kpis.to_validate.first_tenant ?? "aucune demande"}
                  {...(kpis.to_validate.count > 0 ? { action: "Valider", onSelect: () => { patch({ view: "to_validate", requests: "" }); }, selected: filters.view === "to_validate" } : {})}
                />
                <KpiCard icon={Megaphone} label="Annonces à publier" value={kpis.listings_to_publish.count} detail={kpis.listings_to_publish.units.map((unit) => unit.reference).join(", ") || "aucune"} />
                <KpiCard icon={ClipboardList} label="États des lieux à planifier" value={kpis.inspections_to_plan.count} detail="pour les départs en cours" />
              </KpiGrid>

              <ListCard aria-label="Liste des demandes de congé">
                <ListTabs
                  label="Filtrer les demandes de congé par étape"
                  value={filters.view}
                  onValueChange={(view) => { patch({ view: readNoticeFilters({ view }).view, requests: "" }); }}
                  tabs={NOTICE_VIEWS.map((view) => ({ value: view, label: VIEW_LABELS[view], count: counts[view] }))}
                  end={<SavedViews screen="conges" filters={filters} onApply={(saved) => { setFilters(readNoticeFilters(saved)); setPage(1); selection.clear(); }} />}
                >
                  <FilterBar summary={filters.requests === "" ? plural(meta.total, "résultat", "résultats") : undefined} end={<ColumnsMenu columns={NOTICE_COLUMNS} visible={columns} onChange={setColumns} />}>
                    <ListSearch
                      label="Rechercher un congé"
                      placeholder="Locataire, bien…"
                      value={filters.q}
                      onChange={(q) => { patch({ q }); }}
                      fields={NOTICE_SEARCH_FIELDS}
                      field={filters.searchIn}
                      onFieldChange={(searchIn) => { patch({ searchIn: readNoticeFilters({ searchIn }).searchIn }); }}
                    />
                    {groups.map((group) => (
                      <FilterButton key={group.id} label={group.label} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                        <FilterOptions label={tokenLabel(group)} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
                      </FilterButton>
                    ))}
                  </FilterBar>
                  <FilterTokens tokens={tokens} onClearAll={() => { patch({ departure: "", requests: "", view: "current", mandant: "", property: "" }); if (leaseId !== null) router.push(agenceRoutes.conges); }} />
                  <SelectionBar count={selection.selectedIds.length} onClear={selection.clear}>
                    <Button variant="nav" size="sm" onClick={() => { download(selected); }}>Exporter la sélection</Button>
                  </SelectionBar>
                  {filters.requests !== "" ? (
                    <ArchivedRequests key={filters.requests} status={filters.requests} leaseId={leaseId} />
                  ) : (
                    <>
                      {list.data.length === 0 ? (
                        <EmptyState icon={LogOut} title="Aucun congé" description={tokens.length > 0 || filters.q !== "" ? "Aucune demande ne correspond à ces filtres." : "Les congés arrivent ici quand un locataire en dépose un ou que vous l’enregistrez."} />
                      ) : (
                        <CongesApiTable rows={list.data} visible={columns} selection={selection} sort={filters} onSort={patch} todayIso={todayIso} lateIds={lateIds} onAcknowledge={setAcknowledging} />
                      )}
                      <ListFooter
                        summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + list.data.length - 1)} sur ${String(meta.total)}`}
                        pageSize={filters.perPage}
                        onPageSizeChange={(size) => { patch({ perPage: readNoticeFilters({ perPage: size }).perPage }); }}
                        page={meta.page}
                        hasPrevious={meta.page > 1}
                        hasNext={meta.page < meta.last_page}
                        onPrevious={() => { setPage(meta.page - 1); selection.clear(); }}
                        onNext={() => { setPage(meta.page + 1); selection.clear(); }}
                      />
                    </>
                  )}
                </ListTabs>
              </ListCard>
            </>
          );
        }}
      </QueryState>
      {recording ? <RecordNoticeDialog onClose={() => { setRecording(false); void refresh(); }} /> : null}
      {acknowledging === null ? null : <Acknowledge requestId={acknowledging} onClose={() => { setAcknowledging(null); void refresh(); }} />}
    </>
  );
}
