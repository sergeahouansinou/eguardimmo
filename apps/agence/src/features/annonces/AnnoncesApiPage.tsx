"use client";

import { ActionMenu, RegisterFooter, RegisterState, allPages, nextSorting, useRegisterQuery } from "@eguardimmo/gestion";
import { SavedViews } from "@eguardimmo/shell";
import { Badge, Button, ColumnsMenu, ExportButton, FilterBar, Icon, KpiCard, KpiGrid, ListCard, ListTabs, PageHeader, SortHeaderCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from "@eguardimmo/ui";
import { Eye, FilePen, Inbox, Megaphone, Pencil, Plus } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import type { ReactNode } from "react";
import { LinkButton } from "@/features/kit";
import { formatMoney } from "@/features/org/format";
import { orgKey } from "@/features/org/queries";
import { currencyOf } from "@/lib/currency";
import { formatDate } from "@/features/shared/dates";
import { AnnoncesFilters, AnnoncesTokens } from "./AnnoncesFilters";
import { useAnnoncesSource } from "./AnnoncesSourceProvider";
import { KIND_LABELS, PRICE_UNIT_LABELS, STATUS_LABELS, STATUS_TONES, missingLabels } from "./labels";
import { DEFAULT_OVERVIEW_CRITERIA, OVERVIEW_VIEWS, hasOverviewFilters, overviewCriteriaFromSaved, overviewQuery } from "./overview";
import type { OverviewCriteria, OverviewSort } from "./overview";
import { annoncesPaths, editListingHref, listingHref } from "./paths";
import type { OverviewListing } from "./schemas";
import { exportListings } from "./view";

const VIEW_LABELS: Readonly<Record<(typeof OVERVIEW_VIEWS)[number], string>> = { all: "Toutes", published: "Publiées", draft: "Brouillons", archived: "Archivées" };

const COLUMNS: readonly { value: string; label: string; sort?: OverviewSort; numeric?: boolean; locked: boolean }[] = [
  { value: "title", label: "Annonce", sort: "title", locked: true },
  { value: "kind", label: "Type de location", locked: false },
  { value: "place", label: "Ville ou quartier", locked: false },
  { value: "price", label: "Loyer", sort: "price_minor", numeric: true, locked: false },
  { value: "leads", label: "Demandes", locked: false },
  { value: "published", label: "Publiée le", locked: false },
  { value: "status", label: "Statut", locked: false },
];

function leadsText(leads: OverviewListing["leads"]): string {
  const total = `${String(leads.total)} demande${leads.total > 1 ? "s" : ""}`;
  return leads.new === 0 ? total : `${total}, dont ${String(leads.new)} nouvelle${leads.new > 1 ? "s" : ""}`;
}

function cell(listing: OverviewListing, column: string): ReactNode {
  if (column === "title") {
    return (
      <span className="flex min-w-0 flex-col">
        <Link href={listingHref(listing.id)} className="text-action-on-subtle underline-offset-2 hover:underline">{listing.title ?? "Annonce sans titre"}</Link>
        <span className="text-caption font-normal text-fg-subtle">
          {listing.status === "draft" && listing.missing.length > 0 ? `À compléter : ${missingLabels(listing.missing)}` : `Réf. ${listing.publicRef}`}
        </span>
      </span>
    );
  }
  if (column === "kind") return KIND_LABELS[listing.kind];
  if (column === "place") return [listing.neighbourhood, listing.city?.name].filter(Boolean).join(", ") || "—";
  if (column === "price") return listing.price === null ? "—" : `${formatMoney(listing.price)} ${PRICE_UNIT_LABELS[listing.priceUnit]}`;
  if (column === "leads") return leadsText(listing.leads);
  if (column === "published") return listing.publishedAt === null ? "—" : formatDate(listing.publishedAt);
  return <Badge tone={STATUS_TONES[listing.status]}>{STATUS_LABELS[listing.status]}</Badge>;
}

export function AnnoncesApiPage() {
  const source = useAnnoncesSource();
  const router = useRouter();
  const [criteria, setCriteria] = useState<OverviewCriteria>(DEFAULT_OVERVIEW_CRITERIA);
  const [search, setSearch] = useState("");
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(() => COLUMNS.map((column) => column.value));
  const [exporting, setExporting] = useState(false);
  const [exportError, setExportError] = useState(false);

  useEffect(() => {
    const timer = setTimeout(() => { setSearch(criteria.search); }, 300);
    return () => { clearTimeout(timer); };
  }, [criteria.search]);

  const query = { ...overviewQuery({ ...criteria, search }), page, per_page: perPage };
  const overview = useRegisterQuery(orgKey("annonces", "overview", query), () => source.overview(query));
  const data = overview.data;
  const rows = data?.data ?? [];
  const currency = currencyOf(rows.find((row) => row.price !== null)?.price?.currency ?? "");
  const visible = COLUMNS.filter((column) => column.locked || columns.includes(column.value));

  const change = (patch: Partial<OverviewCriteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
  };
  const reset = () => { change({ ...DEFAULT_OVERVIEW_CRITERIA, view: criteria.view }); };

  const exportAll = async () => {
    setExporting(true);
    setExportError(false);
    try {
      const all = await allPages(async (next) => source.overview({ ...overviewQuery(criteria), page: next, per_page: 100 }));
      exportListings(all);
    } catch {
      setExportError(true);
    } finally {
      setExporting(false);
    }
  };

  const create = <LinkButton href={annoncesPaths.create} variant="primary"><Icon icon={Plus} />Nouvelle annonce</LinkButton>;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Suivi" }, { label: "Annonces" }]}
        title="Annonces"
        count={data?.counts.all}
        subtitle="Les annonces de vos biens à louer, avec les demandes reçues."
        actions={
          <>
            <ExportButton disabled={!data || data.meta.total === 0 || exporting} onExport={() => { void exportAll(); }} />
            {create}
          </>
        }
      />
      {exportError ? <p role="alert" className="text-body text-fg-danger">L’export a échoué : réessayez.</p> : null}
      {data ? (
        <KpiGrid>
          <KpiCard label="Publiées" icon={Megaphone} value={data.kpis.published} selected={criteria.view === "published"} onSelect={() => { change({ view: criteria.view === "published" ? "all" : "published" }); }} />
          <KpiCard label="Demandes reçues" icon={Inbox} value={data.kpis.leads_this_month} detail={`ce mois-ci${data.kpis.leads_new > 0 ? `, ${String(data.kpis.leads_new)} à traiter` : ""}`} />
          <KpiCard label="Brouillons" icon={FilePen} value={data.kpis.drafts} detail={data.kpis.drafts > 0 ? "à compléter avant publication" : undefined} selected={criteria.view === "draft"} onSelect={() => { change({ view: criteria.view === "draft" ? "all" : "draft" }); }} />
        </KpiGrid>
      ) : null}
      <ListCard aria-label="Liste des annonces">
        <ListTabs
          label="Vues"
          value={criteria.view}
          onValueChange={(next) => { change({ view: OVERVIEW_VIEWS.find((view) => view === next) ?? "all" }); }}
          tabs={OVERVIEW_VIEWS.map((view) => ({ value: view, label: VIEW_LABELS[view], count: data?.counts[view] }))}
          end={<SavedViews screen="annonces" filters={{ ...criteria }} onApply={(saved) => { change(overviewCriteriaFromSaved(saved)); }} />}
        >
          <FilterBar
            summary={data ? `${String(data.meta.total)} résultat${data.meta.total > 1 ? "s" : ""}` : null}
            end={<ColumnsMenu columns={COLUMNS.map(({ value, label, locked }) => ({ value, label, locked }))} visible={columns} onChange={setColumns} />}
          >
            <AnnoncesFilters criteria={criteria} cities={data?.facets.cities ?? []} currency={currency} onChange={change} />
          </FilterBar>
          <AnnoncesTokens criteria={criteria} cities={data?.facets.cities ?? []} currency={currency} onChange={change} onClearAll={reset} />
          <RegisterState
            rows={data?.data.length}
            isError={overview.isError}
            errorTitle="Les annonces n’ont pas pu être chargées"
            loadingLabel="Chargement des annonces"
            filtered={hasOverviewFilters(criteria)}
            onReset={reset}
            empty={{ icon: Megaphone, title: criteria.view === "all" ? "Aucune annonce" : "Aucune annonce dans ce statut", description: "Créez un brouillon pour préparer votre première annonce.", action: create }}
          >
            <Table density="list" scrollLabel="Annonces" aria-label="Annonces de l’agence">
              <TableHead>
                <TableRow>
                  {visible.map((column) => {
                    const { sort } = column;
                    return sort ? (
                      <SortHeaderCell key={column.value} numeric={column.numeric ?? false} sort={criteria.sort === sort ? criteria.direction : null} onSort={() => { change(nextSorting(criteria, sort)); }}>{column.label}</SortHeaderCell>
                    ) : (
                      <TableHeaderCell key={column.value}>{column.label}</TableHeaderCell>
                    );
                  })}
                  <TableHeaderCell numeric><span className="sr-only">Actions</span></TableHeaderCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {rows.map((listing) => (
                  <TableRow key={listing.id}>
                    {visible.map((column) => <TableCell key={column.value} numeric={column.numeric ?? false}>{cell(listing, column.value)}</TableCell>)}
                    <TableCell numeric>
                      <ActionMenu
                        label={`Plus d’actions, ${listing.title ?? listing.publicRef}`}
                        items={[
                          { id: "view", label: "Ouvrir l’annonce", icon: Eye, onSelect: () => { router.push(listingHref(listing.id)); } },
                          ...(listing.status === "archived" ? [] : [{ id: "edit", label: "Modifier", icon: Pencil, onSelect: () => { router.push(editListingHref(listing.id)); } }]),
                        ]}
                      />
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </RegisterState>
          {overview.isError ? <div className="flex justify-center p-3"><Button variant="secondary" size="sm" onClick={overview.refetch}>Réessayer</Button></div> : null}
          {data && rows.length > 0 ? <RegisterFooter meta={data.meta} shown={rows.length} onPage={setPage} onPerPage={(size) => { setPerPage(size); setPage(1); }} /> : null}
        </ListTabs>
      </ListCard>
    </>
  );
}
