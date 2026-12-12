"use client";

import { Button, Icon, Select, StatCard, Tab, TabList, TabPanel, Tabs } from "@eguardimmo/ui";
import { CreditCard, Eye, Mail, Download, Plus } from "lucide-react";
import Link from "next/link";
import { useMemo, useState } from "react";
import { DataList } from "@/components/ui/DataList";
import type { DataColumn } from "@/components/ui/DataList";
import { PageHeader } from "@/components/ui/PageHeader";
import { PillBadge } from "@/components/ui/PillBadge";
import { QueryState } from "@/components/ui/QueryState";
import { RowMenu } from "@/components/ui/RowMenu";
import { SearchField } from "@/components/ui/SearchField";
import { agenceRoutes, bienHref, locataireHref, mandantHref } from "@/espace/routes";
import { downloadCsv, toCsv } from "@/lib/csv";
import { monthName } from "@/lib/dates";
import { formatEuros, formatEurosExact } from "@/lib/money";
import { bienPill, plural } from "../labels";
import { usePortefeuille } from "../queries";
import { calledMinor, collectedMinor } from "../selectors";
import type { Portefeuille } from "../selectors";
import { NO_FILTERS, buildLines, debtMinor, filterLines, filterOptions, lettingLabel, segmentCounts, toSegment } from "./biensLines";
import type { BienFilters, BienLine } from "./biensLines";

export function BiensPage() {
  const query = usePortefeuille();
  return (
    <QueryState query={query} label="La liste des biens">
      {(index) => <Biens index={index} />}
    </QueryState>
  );
}

function Biens({ index }: { index: Portefeuille }) {
  const { data } = index;
  const [filters, setFilters] = useState<BienFilters>(NO_FILTERS);
  const change = (patch: Partial<BienFilters>) => { setFilters((current) => ({ ...current, ...patch })); };

  const lines = useMemo<BienLine[]>(() => buildLines(index), [index]);
  const counts = segmentCounts(lines, data.todayIso);
  const called = lines.reduce((sum, line) => sum + (line.bail ? calledMinor(line.bail) : 0), 0);
  const collected = lines.reduce((sum, line) => sum + (line.bail ? collectedMinor(line.bail) : 0), 0);
  const debt = lines.reduce((sum, line) => sum + debtMinor(line), 0);
  const rented = lines.filter((line) => line.bail).length;
  const mandantCount = new Set(lines.map((line) => line.mandant?.id)).size;

  const options = filterOptions(lines);
  const mandantOptions = [{ value: "tous", label: "Tous" }, ...options.mandants];
  const tenantOptions = [{ value: "tous", label: "Tous" }, ...options.tenants];
  const cityOptions = [{ value: "toutes", label: "Toutes" }, ...options.cities.map((name) => ({ value: name, label: name }))];
  const kindOptions = [{ value: "tous", label: "Tous" }, ...options.kinds.map((name) => ({ value: name, label: name }))];
  const lettingOptions = [{ value: "tous", label: "Tous" }, { value: "vide", label: "Vide" }, { value: "meuble", label: "Meublé" }];
  const debtOptions = [{ value: "tous", label: "Toutes" }, { value: "avec", label: "Avec une dette" }, { value: "sans", label: "Sans dette" }];

  const filtered = filterLines(lines, filters, data.todayIso);

  const columns: DataColumn<BienLine>[] = [
    {
      id: "lot",
      header: "Bien",
      strong: true,
      cell: ({ bien }) => (
        <>
          <Link href={bienHref(bien.id)} className="hover:underline">
            {bien.name}
          </Link>
          <span className="block text-caption font-normal text-fg-subtle">{`${bien.kind}, ${String(bien.surfaceM2)} m²`}</span>
        </>
      ),
    },
    {
      id: "address",
      header: "Adresse",
      cell: ({ bien }) => (
        <>
          {bien.street}
          <span className="block text-caption text-fg-subtle">{`${bien.postalCode} ${bien.city}`}</span>
        </>
      ),
    },
    { id: "letting", header: "Location", cell: ({ bail }) => lettingLabel(bail) },
    {
      id: "mandant",
      header: "Mandant",
      cell: ({ mandant }) =>
        mandant ? (
          <Link href={mandantHref(mandant.id)} className="hover:underline">
            {mandant.name}
          </Link>
        ) : (
          "—"
        ),
    },
    {
      id: "tenant",
      header: "Locataire",
      cell: ({ tenant }) =>
        tenant ? (
          <Link href={locataireHref(tenant.id)} className="hover:underline">
            {tenant.name}
          </Link>
        ) : (
          "—"
        ),
    },
    { id: "rent", header: "Loyer CC", numeric: true, cell: ({ bail }) => (bail ? formatEurosExact(calledMinor(bail)) : "—") },
    { id: "debt", header: "Dette", numeric: true, cell: (line) => (debtMinor(line) > 0 ? formatEurosExact(debtMinor(line)) : "—") },
    { id: "state", header: "État", cell: ({ bail }) => <PillBadge pill={bienPill(bail, data.todayIso)} /> },
    {
      id: "action",
      header: "Action",
      cell: ({ bien }) => (
        <span className="flex items-center gap-1">
          <Button variant="link" size="sm" asChild>
            <Link href={bienHref(bien.id)} aria-label={`Ouvrir la fiche du lot ${bien.name}`}>
              Ouvrir
            </Link>
          </Button>
          <RowMenu
            label={`Actions pour le lot ${bien.name}`}
            items={[
              { id: "fiche", label: "Voir la fiche", icon: Eye, href: bienHref(bien.id) },
              { id: "ecrire", label: "Écrire au locataire", icon: Mail, href: agenceRoutes.messageNew },
              { id: "paiement", label: "Enregistrer un paiement", icon: CreditCard, href: agenceRoutes.encaissementNew },
            ]}
          />
        </span>
      ),
    },
  ];

  const exportCsv = () => {
    downloadCsv(
      "biens-sous-mandat.csv",
      toCsv(
        ["Bien", "Type", "Adresse", "Location", "Mandant", "Locataire", "Loyer charges comprises (€)", "Dette (€)", "État"],
        filtered.map((line) => [
          line.bien.name,
          line.bien.kind,
          `${line.bien.street}, ${line.bien.postalCode} ${line.bien.city}`,
          lettingLabel(line.bail),
          line.mandant?.name ?? "",
          line.tenant?.name ?? "",
          line.bail ? (calledMinor(line.bail) / 100).toFixed(2) : "",
          (debtMinor(line) / 100).toFixed(2),
          bienPill(line.bail, data.todayIso).label,
        ]),
      ),
    );
  };

  return (
    <>
      <PageHeader
        title="Biens sous mandat"
        description={`${plural(lines.length, "lot rattaché", "lots rattachés")} à ${plural(mandantCount, "mandant", "mandants")}. Un lot appartient toujours à un seul mandat.`}
        actions={
          <>
            <Button variant="secondary" onClick={exportCsv}>
              <Icon icon={Download} />
              Exporter
            </Button>
            <Button asChild>
              <Link href={agenceRoutes.bienNew}>
                <Icon icon={Plus} />
                Ajouter un bien
              </Link>
            </Button>
          </>
        }
      />
      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard compact label="Lots sous mandat" value={lines.length}>
          <span className="text-caption text-fg-subtle">{`${String(rented)} loués, ${lines.length === rented ? "aucun vacant" : plural(lines.length - rented, "vacant", "vacants")}`}</span>
        </StatCard>
        <StatCard compact label="Loyers appelés" value={formatEuros(called)}>
          <span className="text-caption text-fg-subtle">charges comprises, par mois</span>
        </StatCard>
        <StatCard compact label={`Encaissé en ${monthName(data.todayIso)}`} value={formatEuros(collected)}>
          <span className="text-caption text-fg-subtle">{`${String(called === 0 ? 0 : Math.round((collected / called) * 100))} % des loyers appelés`}</span>
        </StatCard>
        <StatCard compact label="Dettes locataires" value={formatEuros(debt)} tone="danger">
          <span className="text-caption text-fg-subtle">{plural(counts.dette, "lot concerné", "lots concernés")}</span>
        </StatCard>
      </div>
      <Tabs value={filters.segment} defaultValue="tous" onValueChange={(next) => { change({ segment: toSegment(next) }); }}>
        <TabList aria-label="Segments de biens">
          <Tab value="tous" count={counts.tous}>Tous</Tab>
          <Tab value="dette" count={counts.dette}>En dette</Tab>
          <Tab value="preavis" count={counts.preavis}>Préavis</Tab>
          <Tab value="vacants" count={counts.vacants}>Vacants</Tab>
          <Tab value="renouveler" count={counts.renouveler}>Mandat à renouveler</Tab>
        </TabList>
        <TabPanel value={filters.segment} className="flex min-w-0 flex-col gap-3">
          <div className="flex flex-wrap items-end gap-2">
            <SearchField label="Rechercher un lot" placeholder="Lot, adresse, locataire, référence…" value={filters.search} onChange={(event) => { change({ search: event.target.value }); }} className="w-full sm:w-72" />
            <Select label="Type de location" placeholder="Tous" options={lettingOptions} value={filters.letting} onValueChange={(next) => { change({ letting: next === "vide" || next === "meuble" ? next : "tous" }); }} className="w-40" />
            <Select label="Type de bien" placeholder="Tous" options={kindOptions} value={filters.kind} onValueChange={(next) => { change({ kind: next }); }} className="w-40" />
            <Select label="Ville ou quartier" placeholder="Toutes" options={cityOptions} value={filters.city} onValueChange={(next) => { change({ city: next }); }} className="w-48" />
            <Select label="Mandant" placeholder="Tous" options={mandantOptions} value={filters.mandantId} onValueChange={(next) => { change({ mandantId: next }); }} className="w-48" />
            <Select label="Locataire" placeholder="Tous" options={tenantOptions} value={filters.tenantId} onValueChange={(next) => { change({ tenantId: next }); }} className="w-48" />
            <Select label="Dette" placeholder="Toutes" options={debtOptions} value={filters.debt} onValueChange={(next) => { change({ debt: next === "avec" || next === "sans" ? next : "tous" }); }} className="w-44" />
          </div>
          <DataList
            label="Liste des biens sous mandat"
            rows={filtered}
            columns={columns}
            rowKey={(line) => line.bien.id}
            resetKey={JSON.stringify(filters)}
            emptyTitle="Aucun lot ne correspond"
            emptyDescription="Modifiez la recherche ou retirez un filtre."
          />
        </TabPanel>
      </Tabs>
    </>
  );
}
