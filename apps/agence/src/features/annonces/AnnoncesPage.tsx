"use client";

import { Alert, Badge, Button, EmptyState, Icon, Select, Tab, TabList, TabPanel, Tabs } from "@eguardimmo/ui";
import { Download, Megaphone } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { SearchField } from "@/components/ui/SearchField";
import { DataTable, Kpi, KpiGrid, LinkButton, PageFrame } from "@/features/kit";
import type { Column } from "@/features/kit";
import { formatMoney } from "@/features/org/format";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { formatDate } from "@/features/shared/dates";
import { useListings } from "./hooks";
import { CATEGORY_LABELS, KIND_LABELS, PRICE_UNIT_LABELS, STATUS_LABELS, STATUS_TONES } from "./labels";
import { annoncesPaths, listingHref } from "./paths";
import { KINDS, STATUSES } from "./schemas";
import type { Listing, Status } from "./schemas";
import { NO_LISTING_FILTERS, RENT_BANDS, draftsToComplete, exportListings, filterListings, placeOptions, statusCounts, toKind, toRentBand } from "./view";
import type { ListingFilters } from "./view";

type Filter = Status | "all";

const TABS = [
  { value: "all", label: "Toutes" },
  { value: "published", label: "Publiées" },
  { value: "draft", label: "Brouillons" },
  { value: "archived", label: "Archivées" },
] as const;

function isFilter(value: string): value is Filter {
  return value === "all" || (STATUSES as readonly string[]).includes(value);
}

const COLUMNS: readonly Column<Listing>[] = [
  {
    id: "title",
    header: "Annonce",
    role: "title",
    cell: (listing) => (
      <span className="flex flex-col">
        <Link href={listingHref(listing.id)} className="inline-flex min-h-11 items-center text-action-on-subtle underline underline-offset-2">
          {listing.title ?? "Annonce sans titre"}
        </Link>
        <span className="text-caption font-normal text-fg-subtle">Réf. {listing.publicRef}</span>
      </span>
    ),
  },
  { id: "kind", header: "Type", cell: (listing) => `${KIND_LABELS[listing.kind]}, ${CATEGORY_LABELS[listing.category].toLowerCase()}` },
  { id: "city", header: "Ville", cell: (listing) => listing.city?.name ?? <span className="text-fg-subtle">À renseigner</span> },
  { id: "price", header: "Prix", numeric: true, cell: (listing) => (listing.price === null ? "" : `${formatMoney(listing.price)} ${PRICE_UNIT_LABELS[listing.priceUnit]}`) },
  { id: "published", header: "Publiée le", cell: (listing) => (listing.publishedAt === null ? "" : formatDate(listing.publishedAt)) },
  { id: "status", header: "Statut", role: "status", cell: (listing) => <Badge tone={STATUS_TONES[listing.status]}>{STATUS_LABELS[listing.status]}</Badge> },
];

export function AnnoncesPage() {
  const [filter, setFilter] = useState<Filter>("all");
  const [filters, setFilters] = useState<ListingFilters>(NO_LISTING_FILTERS);
  const listings = useListings(filter === "all" ? null : filter);
  const everything = useListings(null);
  const change = (patch: Partial<ListingFilters>) => {
    setFilters((current) => ({ ...current, ...patch }));
  };
  const counts = everything.data !== undefined && !everything.hasMore ? statusCounts(everything.data) : null;
  const drafts = everything.data === undefined ? null : draftsToComplete(everything.data);
  const rows = listings.data === undefined ? [] : filterListings(listings.data, filters);
  const places = [{ value: "all", label: "Tous" }, ...placeOptions(listings.data ?? []).map((place) => ({ value: place, label: place }))];
  const kinds = [{ value: "all", label: "Tous" }, ...KINDS.map((kind) => ({ value: kind, label: KIND_LABELS[kind] }))];

  return (
    <PageFrame
      crumbs={[{ label: "Annonces" }]}
      title="Annonces"
      description="Les annonces que votre agence diffuse sur la place de marché. Un brouillon n’est visible que de vous, une annonce archivée ne l’est plus de personne."
      actions={
        <>
          <Button variant="secondary" disabled={rows.length === 0} onClick={() => { exportListings(rows); }}>
            <Icon icon={Download} />
            Exporter
          </Button>
          <LinkButton href={annoncesPaths.create} variant="primary">Nouvelle annonce</LinkButton>
        </>
      }
    >
      {drafts ? (
        <KpiGrid columns={3}>
          <Kpi
            label="Brouillons à compléter"
            value={drafts.count}
            hint={drafts.count === 0 ? "Rien à compléter" : `Manque : ${drafts.missing}${everything.hasMore ? " (annonces chargées)" : ""}`}
          />
        </KpiGrid>
      ) : null}
      <Tabs
        value={filter}
        defaultValue="all"
        onValueChange={(value) => {
          if (isFilter(value)) setFilter(value);
        }}
      >
        <TabList aria-label="Filtrer par statut">
          {TABS.map((tab) => (
            <Tab key={tab.value} value={tab.value} count={counts?.[tab.value]}>
              {tab.label}
            </Tab>
          ))}
        </TabList>
        <TabPanel value={filter} className="flex min-w-0 flex-col gap-3">
          <div className="flex flex-wrap items-end gap-2">
            <SearchField label="Rechercher une annonce" placeholder="Titre, ville, référence…" value={filters.search} onChange={(event) => { change({ search: event.target.value }); }} className="w-full sm:w-72" />
            <Select label="Type de location" placeholder="Tous" options={kinds} value={filters.kind} onValueChange={(next) => { change({ kind: toKind(next) }); }} className="w-44" />
            <Select label="Ville ou quartier" placeholder="Tous" options={places} value={filters.place} onValueChange={(next) => { change({ place: next }); }} className="w-52" />
            <Select label="Loyer" placeholder="Tous" options={RENT_BANDS} value={filters.rent} onValueChange={(next) => { change({ rent: toRentBand(next) }); }} className="w-44" />
          </div>
          {listings.isError ? (
            <QueryFailure error={listings.error} label="Les annonces" onRetry={listings.refetch} />
          ) : listings.isPending || listings.data === undefined ? (
            <LoadingPanel label="Les annonces" />
          ) : listings.data.length === 0 ? (
            <EmptyState
              icon={Megaphone}
              title={filter === "all" ? "Aucune annonce" : "Aucune annonce dans ce statut"}
              description={filter === "all" ? "Créez un brouillon pour préparer votre première annonce." : "Changez de filtre pour voir les autres annonces."}
            />
          ) : rows.length === 0 ? (
            <EmptyState
              icon={Megaphone}
              title="Aucune annonce ne correspond"
              description="Modifiez la recherche ou retirez un filtre."
            >
              <Button variant="secondary" onClick={() => { setFilters(NO_LISTING_FILTERS); }}>
                Réinitialiser les filtres
              </Button>
            </EmptyState>
          ) : (
            <>
              <p className="text-caption text-fg-subtle" aria-live="polite">{`${String(rows.length)} ${rows.length > 1 ? "résultats" : "résultat"}${listings.hasMore ? " parmi les annonces chargées" : ""}`}</p>
              <DataTable caption="Annonces de l’agence" columns={COLUMNS} rows={rows} getRowId={(listing) => listing.id} />
              {listings.moreError ? <Alert tone="danger" title="La suite n’a pas pu être chargée">{listings.moreError.message}</Alert> : null}
              {listings.hasMore ? (
                <div>
                  <Button variant="secondary" loading={listings.isFetchingMore} onClick={listings.fetchMore}>
                    Afficher plus d’annonces
                  </Button>
                </div>
              ) : null}
            </>
          )}
        </TabPanel>
      </Tabs>
    </PageFrame>
  );
}
