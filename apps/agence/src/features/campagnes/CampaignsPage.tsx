"use client";

import { CampaignsGuard, useAudiences, useCampaignsConfig } from "@eguardimmo/messagerie";
import { SavedViews } from "@eguardimmo/shell";
import {
  Alert,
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
  Skeleton,
  useSelection,
} from "@eguardimmo/ui";
import { Building2, CalendarClock, ListFilter, Mail, Plus, Users } from "lucide-react";
import { useState } from "react";
import { useDebounced } from "@/features/portefeuille/api/listState";
import { plural } from "@/features/portefeuille/labels";
import { CAMPAIGN_COLUMNS, CampaignsTable, recipientCountOf } from "./CampaignsTable";
import { SEARCH_FIELDS, readCampaignFilters } from "./listFilters";
import type { CampaignFilters } from "./listFilters";
import { useCampaignList } from "./listSource";

const CAMPAIGNS_SUBTITLE = "Un même e-mail envoyé à plusieurs locataires ou mandants, avec le suivi de lecture.";

const STATUS_OPTIONS = [
  { value: "sent", label: "Envoyées" },
  { value: "scheduled", label: "Programmées" },
  { value: "draft", label: "Brouillons" },
  { value: "sending", label: "En cours" },
  { value: "cancelled", label: "Annulées" },
];
const PERIOD_OPTIONS = [
  { value: "month", label: "Ce mois-ci" },
  { value: "quarter", label: "3 derniers mois" },
  { value: "year", label: "Cette année" },
];

const monthName = (date: Date): string => new Intl.DateTimeFormat("fr-FR", { month: "long", timeZone: "Europe/Paris" }).format(date);

function ListBody() {
  const { routes, Link, now, capabilities } = useCampaignsConfig();
  const [filters, setFilters] = useState<CampaignFilters>(() => readCampaignFilters({}));
  const [page, setPage] = useState(1);
  const [columns, setColumns] = useState<string[]>(CAMPAIGN_COLUMNS.map((column) => column.value));
  const needle = useDebounced(filters.q.trim(), 300);
  const list = useCampaignList(filters, needle, page);
  const audiences = useAudiences();
  const buildings = audiences.data?.find((option) => option.audience === "tenants")?.buildings ?? [];
  const rows = list.data?.rows ?? [];
  const selection = useSelection(rows.map((row) => row.id));

  const patch = (change: Partial<CampaignFilters>) => {
    setFilters((current) => ({ ...current, ...change }));
    setPage(1);
    selection.clear();
  };

  const header = (
    <PageHeader
      Link={Link}
      breadcrumb={[{ label: "Suivi" }, { label: "Campagnes" }]}
      title="Campagnes"
      subtitle={CAMPAIGNS_SUBTITLE}
      actions={
        <Button asChild>
          <Link href={routes.newCampaign}>
            <Icon icon={Plus} />
            Nouvelle campagne
          </Link>
        </Button>
      }
    />
  );

  if (list.data === undefined) {
    return (
      <>
        {header}
        {list.isError ? (
          <Alert tone="danger" title={list.error.message}>
            <Button variant="secondary" size="sm" className="mt-2" onClick={() => { void list.refetch(); }}>Réessayer</Button>
          </Alert>
        ) : (
          <div role="status" aria-label="Chargement des campagnes" className="flex flex-col gap-2">
            <Skeleton shape="block" className="h-20" />
            <Skeleton shape="block" className="h-40" />
          </div>
        )}
      </>
    );
  }

  const { stats, counts, meta } = list.data;
  const filtered = needle !== "" || filters.building !== "" || filters.period !== "" || filters.audience !== "" || filters.status !== "";
  const groups = [
    { id: "status", label: "Statut", icon: ListFilter, value: filters.status, options: STATUS_OPTIONS, set: (value: string) => { patch({ status: readCampaignFilters({ status: value }).status }); } },
    { id: "period", label: "Envoi", icon: CalendarClock, value: filters.period, options: PERIOD_OPTIONS, set: (value: string) => { patch({ period: readCampaignFilters({ period: value }).period }); } },
    ...(capabilities.audiences.includes("mandants")
      ? [{ id: "audience", label: "Destinataires", icon: Users, value: filters.audience, options: [{ value: "tenants", label: "Locataires" }, { value: "mandants", label: "Mandants" }], set: (value: string) => { patch({ audience: readCampaignFilters({ audience: value }).audience }); } }]
      : []),
    ...(buildings.length > 0
      ? [{ id: "building", label: "Plus de filtres", icon: Building2, value: filters.building, options: buildings.map((item) => ({ value: item.id, label: item.name })), set: (value: string) => { patch({ building: readCampaignFilters({ building: value }).building }); } }]
      : []),
  ];
  const labelOf = (group: (typeof groups)[number]) => group.options.find((option) => option.value === group.value)?.label ?? group.value;
  const tokenLabel = (id: string, label: string) => (id === "building" ? "Immeuble" : label);
  const tabs = [
    { value: "all", label: "Toutes", count: counts.all },
    { value: "sent", label: "Envoyées", count: counts.sent },
    { value: "scheduled", label: "Programmées", count: counts.scheduled },
    { value: "draft", label: "Brouillons", count: counts.draft },
    ...(counts.sending > 0 || filters.status === "sending" ? [{ value: "sending", label: "En cours", count: counts.sending }] : []),
    ...(counts.cancelled > 0 || filters.status === "cancelled" ? [{ value: "cancelled", label: "Annulées", count: counts.cancelled }] : []),
  ];
  const first = meta.total === 0 ? 0 : (meta.page - 1) * meta.per_page + 1;
  const selectedRecipients = rows
    .filter((row) => selection.isSelected(row.id))
    .reduce((sum, row) => sum + (recipientCountOf(row) ?? 0), 0);

  return (
    <>
      {header}
      <KpiGrid>
        <KpiCard label={`Campagnes en ${monthName(now())}`} value={stats.this_month} detail={plural(stats.scheduled, "programmée", "programmées")} />
        <KpiCard
          label="Taux de lecture moyen"
          value={stats.read_rate_percent === null ? "—" : `${String(stats.read_rate_percent)} %`}
          detail={`${String(stats.read_count)} lus sur ${String(stats.sent_count)} envois`}
        />
        <KpiCard
          label="Échecs d’envoi"
          value={stats.failures}
          tone={stats.failures > 0 ? "danger" : "default"}
          detail={plural(stats.skipped_no_email, "destinataire sans e-mail valide", "destinataires sans e-mail valide")}
        />
      </KpiGrid>
      <ListCard aria-label="Liste des campagnes">
        <ListTabs
          label="Filtrer les campagnes"
          tabs={tabs}
          value={filters.status === "" ? "all" : filters.status}
          onValueChange={(value) => { patch({ status: readCampaignFilters({ status: value === "all" ? "" : value }).status }); }}
          end={<SavedViews screen="campagnes" filters={filters} onApply={(saved) => { patch(readCampaignFilters(saved)); }} />}
        >
          <FilterBar end={<ColumnsMenu columns={CAMPAIGN_COLUMNS} visible={columns} onChange={setColumns} />}>
            <ListSearch
              label="Rechercher une campagne"
              placeholder="Nom de la campagne…"
              value={filters.q}
              onChange={(q) => { patch({ q }); }}
              fields={SEARCH_FIELDS}
              field={filters.searchIn}
              onFieldChange={(searchIn) => { patch({ searchIn: readCampaignFilters({ searchIn }).searchIn }); }}
            />
            {groups.map((group) => (
              <FilterButton key={group.id} label={group.label} icon={group.icon} {...(group.value === "" ? {} : { value: labelOf(group), onClear: () => { group.set(""); } })}>
                <FilterOptions label={tokenLabel(group.id, group.label)} options={group.options} selected={group.value === "" ? [] : [group.value]} onChange={(next) => { group.set(next.at(-1) ?? ""); }} single />
              </FilterButton>
            ))}
          </FilterBar>
          <FilterTokens
            tokens={groups.filter((group) => group.value !== "").map((group) => ({ id: group.id, label: tokenLabel(group.id, group.label), value: labelOf(group), onRemove: () => { group.set(""); } }))}
            onClearAll={() => { patch({ status: "", period: "", audience: "", building: "" }); }}
          />
          <SelectionBar count={selection.selectedIds.length} onClear={selection.clear} summary={plural(selectedRecipients, "destinataire", "destinataires")} />
          {rows.length === 0 ? (
            <EmptyState
              icon={Mail}
              title={filtered ? "Aucune campagne ne correspond à ces filtres" : "Aucune campagne ici"}
              description={filtered ? "Modifiez la recherche ou un filtre." : "Créez une campagne pour écrire à plusieurs personnes à la fois."}
            />
          ) : (
            <CampaignsTable
              rows={rows}
              visible={columns}
              selection={selection}
              sort={filters}
              onSort={(column) => { patch({ sort: column, direction: filters.sort === column && filters.direction === "asc" ? "desc" : "asc" }); }}
            />
          )}
          <ListFooter
            summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + rows.length - 1)} sur ${String(meta.total)}`}
            pageSize={filters.perPage}
            onPageSizeChange={(size) => { patch({ perPage: readCampaignFilters({ perPage: size }).perPage }); }}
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
}

export function AgencyCampaignsPage() {
  return (
    <CampaignsGuard>
      <ListBody />
    </CampaignsGuard>
  );
}
