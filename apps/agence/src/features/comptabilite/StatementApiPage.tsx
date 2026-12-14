"use client";

import { Alert, Button, Chip, ColumnsMenu, EmptyState, FilterBar, FilterButton, FilterOptions, FilterTokens, Icon, KpiCard, KpiGrid, ListCard, ListFooter, ListSearch, PageHeader, Select, TextField } from "@eguardimmo/ui";
import { ArrowLeftRight, Download, FileText, SlidersHorizontal } from "lucide-react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useState } from "react";
import { useNotify } from "@/features/kit";
import { formatMoney } from "@/features/org/format";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { formatDate } from "@/features/shared/dates";
import { downloadCsv, toCsv } from "@/lib/csv";
import { useDebounced } from "../portefeuille/api/listState";
import { useApiLeases, useLedgerApi, useMovements } from "./api/hooks";
import type { LeaseMovements } from "./api/schemas";
import type { MovementsQuery } from "./api/source";
import { JournalTable, LINE_COLUMNS } from "./JournalTable";
import { LetteringFilter } from "./LedgerFilters";
import { collectLines, statementLinesCsvRows } from "./lineExport";
import { periodError } from "./lineFilters";
import type { LineFilters } from "./lineFilters";
import { comptabilitePaths } from "./paths";
import { currencyChoices, defaultPeriod, periodPresets } from "./statementForm";

const GRID_COLUMNS = LINE_COLUMNS.filter((column) => column.value !== "account");
const MOVEMENTS = [
  { value: "debit", label: "Débits (appels)" },
  { value: "credit", label: "Crédits (règlements)" },
];

interface Display {
  q: string;
  movement: "debit" | "credit" | undefined;
  lettering: LineFilters["lettering"];
}

const NO_DISPLAY: Display = { q: "", movement: undefined, lettering: "all" };

function closingLabel(movements: LeaseMovements): string {
  if (movements.closing.amount > 0) return "Reste dû par le locataire";
  if (movements.closing.amount < 0) return "Trop-perçu du locataire";
  return "Compte soldé";
}

export function StatementApiPage() {
  const notify = useNotify();
  const api = useLedgerApi();
  const requested = useSearchParams().get("bail") ?? "";
  const leases = useApiLeases();
  const [today] = useState(todayIso);
  const [period, setPeriod] = useState(() => defaultPeriod(todayIso()));
  const [lease, setLease] = useState(requested);
  const [currency, setCurrency] = useState("");
  const [display, setDisplay] = useState(NO_DISPLAY);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(() => GRID_COLUMNS.map((column) => column.value));
  const [exporting, setExporting] = useState(false);
  const search = useDebounced(display.q);

  const chosen = leases.data?.find((option) => option.id === lease);
  const effectiveCurrency = currency === "" ? (chosen?.currency ?? "EUR") : currency;
  const invalid = periodError(period.from, period.to);
  const ready = chosen !== undefined && invalid === undefined && period.from !== "" && period.to !== "";
  const queryFor = (pageNumber: number, size: number, q: string): MovementsQuery => ({
    currency: effectiveCurrency,
    from: period.from,
    to: period.to,
    q: q.trim() === "" ? undefined : q.trim(),
    movement: display.movement,
    lettering: display.lettering === "all" ? undefined : display.lettering,
    page: pageNumber,
    perPage: size,
  });
  const query = useMovements(ready ? lease : null, ready ? queryFor(page, perPage, search) : null);
  const data = query.data;

  const change = (next: Partial<Display>) => {
    setDisplay((current) => ({ ...current, ...next }));
    setPage(1);
  };
  const changePeriod = (next: Partial<typeof period>) => {
    setPeriod((current) => ({ ...current, ...next }));
    setPage(1);
  };

  const exportCsv = async () => {
    if (chosen === undefined) return;
    setExporting(true);
    try {
      const all = await collectLines((pageNumber, size) => api.movements(chosen.id, { ...queryFor(pageNumber, size, ""), movement: undefined, lettering: undefined }));
      if (all.truncated) notify.warning("Export limité aux premières lignes : réduisez la période.");
      downloadCsv(`releve-${chosen.reference}-${period.from}-${period.to}.csv`, toCsv(["Date", "Journal", "Pièce", "Libellé", "Débit", "Crédit", "Solde"], statementLinesCsvRows(all.lines)));
    } catch (error) {
      notify.error("Export impossible", error instanceof Error ? error.message : undefined);
    } finally {
      setExporting(false);
    }
  };

  const summary = data?.summary;
  const rate = summary === undefined || summary.called.amount <= 0 ? undefined : `${String(Math.round((summary.paid.amount * 100) / summary.called.amount))} %`;
  const movementLabel = MOVEMENTS.find((option) => option.value === display.movement)?.label;
  const tokens = [
    ...(movementLabel === undefined ? [] : [{ id: "movement", label: "Mouvement", value: movementLabel, onRemove: () => { change({ movement: undefined }); } }]),
    ...(display.lettering === "all" ? [] : [{ id: "lettering", label: "Lettrage", value: display.lettering === "open" ? "non lettrées" : "lettrées", onRemove: () => { change({ lettering: "all" }); } }]),
  ];
  const first = data === undefined || data.total === 0 ? 0 : (data.page - 1) * data.perPage + 1;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Comptabilité", href: comptabilitePaths.accounts }, { label: "Relevé de compte" }]}
        title="Relevé de compte"
        subtitle="Le compte d’un bail ligne à ligne : appels, paiements, régularisations et solde progressif."
        actions={
          <Button variant="secondary" loading={exporting} disabled={data === undefined} onClick={() => { void exportCsv(); }}>
            <Icon icon={Download} />
            Exporter (CSV)
          </Button>
        }
      />
      {leases.isError ? <QueryFailure error={leases.error} label="La liste des baux" onRetry={leases.refetch} /> : null}
      <div role="group" aria-label="Critères du relevé" className="flex flex-col gap-2 rounded-lg border border-line bg-surface p-3">
        <div className="grid gap-2 sm:grid-cols-2 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)_minmax(0,1fr)]">
          <Select
            label="Bail"
            placeholder={leases.data === undefined ? "Chargement des baux" : "Choisir un bail"}
            options={(leases.data ?? []).map((option) => ({ value: option.id, label: option.label }))}
            value={lease}
            onValueChange={(value) => { setLease(value); setCurrency(""); setPage(1); }}
            searchable
            searchPlaceholder="Rechercher un bail"
            disabled={leases.data === undefined}
          />
          <TextField label="Du" placeholder="AAAA-MM-JJ" type="date" value={period.from} onChange={(event) => { changePeriod({ from: event.target.value }); }} />
          <TextField label="Au" placeholder="AAAA-MM-JJ" type="date" value={period.to} error={invalid} onChange={(event) => { changePeriod({ to: event.target.value }); }} />
        </div>
        <div role="group" aria-label="Périodes prédéfinies" className="flex flex-wrap gap-2">
          {periodPresets(today).map((preset) => (
            <Chip key={preset.id} pressed={period.from === preset.from && period.to === preset.to} onClick={() => { changePeriod({ from: preset.from, to: preset.to }); }}>
              {preset.label}
            </Chip>
          ))}
        </div>
      </div>
      {!ready ? (
        <Alert tone="info">Choisissez un bail et une période pour afficher le relevé.</Alert>
      ) : query.isError ? (
        <QueryFailure error={query.error} label="Le relevé" onRetry={query.refetch} />
      ) : (
        <>
          {summary === undefined ? null : (
            <KpiGrid>
              <KpiCard label="Solde" value={formatMoney(summary.balance, { signed: true })} detail={`à jour au ${formatDate(summary.asOf)}`} />
              <KpiCard label="Total appelé" value={formatMoney(summary.called)} detail="depuis l’entrée" />
              <KpiCard label="Total réglé" value={formatMoney(summary.paid)} detail={rate} />
              <KpiCard label="Dépôt de garantie" value={formatMoney(summary.depositHeld)} detail="détenu pour le mandant" />
            </KpiGrid>
          )}
          {data === undefined ? null : (
            <p className="text-body font-medium text-fg">
              {closingLabel(data)}
              <span className="ml-2 font-normal text-fg-subtle">{`Solde d’ouverture au ${formatDate(period.from)} : ${formatMoney(data.opening, { signed: true })}`}</span>
            </p>
          )}
          <ListCard aria-label="Mouvements">
            <FilterBar summary={data === undefined ? undefined : `${String(data.total)} ${data.total > 1 ? "mouvements" : "mouvement"}`} end={<ColumnsMenu columns={GRID_COLUMNS} visible={columns} onChange={setColumns} />}>
              <ListSearch label="Rechercher un mouvement" placeholder="Libellé, pièce, montant…" value={display.q} onChange={(q) => { change({ q }); }} />
              <FilterButton label="Mouvement" icon={ArrowLeftRight} {...(movementLabel === undefined ? {} : { value: movementLabel, onClear: () => { change({ movement: undefined }); } })}>
                <FilterOptions label="Mouvement" options={MOVEMENTS} selected={display.movement === undefined ? [] : [display.movement]} onChange={(next) => { const value = next.at(-1); change({ movement: value === "debit" || value === "credit" ? value : undefined }); }} single />
              </FilterButton>
              <LetteringFilter value={display.lettering} onChange={(lettering) => { change({ lettering }); }} />
              <FilterButton label="Plus de filtres" icon={SlidersHorizontal} {...(currency === "" ? {} : { count: 1, onClear: () => { setCurrency(""); setPage(1); } })}>
                <FilterOptions label="Devise" options={currencyChoices(chosen).map((code) => ({ value: code, label: code }))} selected={[effectiveCurrency]} onChange={(next) => { setCurrency(next.at(-1) ?? ""); setPage(1); }} single />
              </FilterButton>
            </FilterBar>
            <FilterTokens tokens={tokens} onClearAll={() => { change(NO_DISPLAY); }} />
            {data === undefined ? (
              <LoadingPanel label="Le relevé" />
            ) : data.lines.length === 0 ? (
              <EmptyState
                icon={FileText}
                title={tokens.length > 0 || search !== "" ? "Aucun mouvement ne correspond" : "Aucun mouvement sur la période"}
                description={tokens.length > 0 || search !== "" ? "Élargissez la recherche ou retirez un filtre." : "Ce bail n’a ni appel ni règlement entre ces deux dates."}
              />
            ) : (
              <JournalTable
                label="Mouvements du compte locataire"
                columns={GRID_COLUMNS.filter((column) => columns.includes(column.value)).map((column) => column.value)}
                sections={[{ key: "lines", lines: data.lines }]}
                formatBalance={(money) => formatMoney(money, { signed: true })}
                total={{ label: `Solde au ${formatDate(period.to)}`, debit: data.debit, credit: data.credit, balance: formatMoney(data.closing, { signed: true }) }}
              />
            )}
            {data === undefined ? null : (
              <ListFooter
                summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + data.lines.length - 1)} sur ${String(data.total)}`}
                pageSize={perPage}
                onPageSizeChange={(size) => { setPerPage(size); setPage(1); }}
                page={data.page}
                hasPrevious={data.page > 1}
                hasNext={data.page * data.perPage < data.total}
                onPrevious={() => { setPage(data.page - 1); }}
                onNext={() => { setPage(data.page + 1); }}
              />
            )}
          </ListCard>
          <Alert tone="info">Un solde positif est dû par le locataire ; un solde négatif est un trop-perçu.</Alert>
        </>
      )}
    </>
  );
}
