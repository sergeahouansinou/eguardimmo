"use client";

import { SavedViews } from "@eguardimmo/shell";
import { Button, Chip, ColumnsMenu, EmptyState, FilterBar, FilterTokens, Icon, ListCard, ListFooter, ListTabs, PageHeader, useSelection } from "@eguardimmo/ui";
import { BookOpen, Download, Link2, ScrollText } from "lucide-react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useState } from "react";
import { agenceRoutes } from "@/espace/routes";
import { LinkButton, useNotify } from "@/features/kit";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { downloadCsv, toCsv } from "@/lib/csv";
import { yearMonth } from "@/lib/dates";
import { useDebounced } from "../portefeuille/api/listState";
import { AccountsSidePanel } from "./AccountsSidePanel";
import { useApiLeases, useBalances, useLedgerApi, useLines, useParties } from "./api/hooks";
import type { LineGroup } from "./api/schemas";
import { JournalTable, LINE_COLUMNS } from "./JournalTable";
import type { LineSection } from "./JournalTable";
import { AccountFilter, PartyFilter } from "./LedgerFilters";
import { LedgerKpis } from "./LedgerKpis";
import { balanceText } from "./ledgerView";
import { LetteringBar, useLettering } from "./lettering";
import { LINES_CSV_HEADER, collectLines, linesCsvRows } from "./lineExport";
import { LineFilterBar, periodText } from "./LineFilterBar";
import { currenciesOf, defaultCurrency, linesQuery, periodError, readLineFilters, savedLineFilters } from "./lineFilters";
import type { LineFilters } from "./lineFilters";
import { JOURNAL_LABELS } from "./labels";
import { comptabilitePaths } from "./paths";
import { defaultPeriod } from "./statementForm";
import { TrialBalanceTable } from "./TrialBalanceTable";

const ALL = "all";
const GRID_COLUMNS = LINE_COLUMNS.filter((column) => column.value !== "account");

export function GrandLivrePage() {
  const router = useRouter();
  const notify = useNotify();
  const api = useLedgerApi();
  const wanted = useSearchParams().get("compte") ?? "";
  const [today] = useState(todayIso);
  const [initial] = useState((): LineFilters => ({ ...readLineFilters({}), ...defaultPeriod(todayIso()), account: wanted }));
  const [filters, setFilters] = useState(initial);
  const [tab, setTab] = useState("entries");
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(() => GRID_COLUMNS.map((column) => column.value));
  const [exporting, setExporting] = useState(false);
  const search = useDebounced(filters.q);
  const balances = useBalances(today);
  const leases = useApiLeases();

  const accounts = balances.data;
  const tenantAccount = accounts?.find((account) => account.role === "tenant_receivable") ?? accounts?.[0];
  const accountId = filters.account === "" ? (tenantAccount?.id ?? "") : filters.account === ALL ? "" : filters.account;
  const account = accounts?.find((candidate) => candidate.id === accountId);
  const currency = filters.currency === "" ? defaultCurrency(accounts) : filters.currency;
  const invalid = periodError(filters.from, filters.to);
  const effective = { ...filters, account: accountId };
  const queryFor = (pageNumber: number, size: number, q: string) => linesQuery(effective, { currency, search: q, page: pageNumber, perPage: size, order: accountId === "" ? "date" : "party" });
  const lines = useLines(accounts === undefined || invalid !== undefined ? null : queryFor(page, perPage, search));
  const parties = useParties(accountId === "" ? null : accountId, currency, filters.to || today);
  const trial = useBalances(filters.to || today, filters.from || undefined, tab === "balance" && invalid === undefined);
  const closing = useBalances(filters.to || today, undefined, invalid === undefined);

  const data = lines.data;
  const selection = useSelection(data?.lines.map((line) => line.id) ?? []);
  const selectedLines = data?.lines.filter((line) => selection.isSelected(line.id)) ?? [];
  const lettering = useLettering(selectedLines, selection.clear);

  const patch = (changes: Partial<LineFilters>) => {
    setFilters((current) => ({ ...current, ...changes, ...(changes.account === undefined || changes.account === current.account ? {} : { party: "", debtorsOnly: changes.debtorsOnly ?? false }) }));
    setPage(1);
    selection.clear();
  };

  const nameOf = (id: string) => parties.data?.items.find((item) => item.party.id === id)?.party.name ?? "Tiers choisi";
  const unitsOf = (group: LineGroup) => [...new Set(group.leaseIds.map((id) => leases.data?.find((lease) => lease.id === id)?.unit).filter((unit) => unit !== undefined))].join(", ");
  const balanceOf = (money: Parameters<typeof balanceText>[0]) => balanceText(money, account?.normalSide ?? "debit");

  const sections: LineSection[] =
    data === undefined
      ? []
      : accountId === ""
        ? [{ key: ALL, lines: data.lines }]
        : data.groups.map((group) => {
            const name = group.party === null ? "Écritures sans tiers" : (group.party.name ?? "Tiers sans nom");
            return {
              key: group.party?.id ?? "sans-tiers",
              title: (
                <span className="flex flex-wrap items-baseline justify-between gap-2">
                  <span>{[account?.code, name, unitsOf(group)].filter(Boolean).join(" · ")}</span>
                  {group.opening.amount === 0 ? null : <span className="text-caption font-normal text-fg-subtle">Ouverture : {balanceOf(group.opening)}</span>}
                </span>
              ),
              lines: data.lines.filter((line) => (line.party?.id ?? null) === (group.party?.id ?? null)),
              total: { label: `Total ${name}`, debit: group.debit, credit: group.credit, balance: balanceOf(group.closing) },
            };
          });

  const narrowed = filters.party !== "" || filters.journals.length > 0 || filters.lettering !== "all" || filters.side !== "" || filters.amountMin !== "" || filters.amountMax !== "" || search !== "" || filters.debtorsOnly;
  const accountClosing = closing.data?.find((candidate) => candidate.id === accountId)?.balances.find((balance) => balance.currency === currency);
  const grandTotal =
    data === undefined
      ? undefined
      : {
          label: account === undefined ? "Total" : `Total ${account.code} ${account.label}${filters.debtorsOnly ? ", débiteurs" : ""}`,
          debit: data.debit,
          credit: data.credit,
          balance: narrowed || accountClosing === undefined ? undefined : balanceOf(accountClosing),
        };

  const exportCsv = async () => {
    setExporting(true);
    try {
      const all = await collectLines((pageNumber, size) => api.lines(queryFor(pageNumber, size, filters.q)));
      if (all.truncated) notify.warning("Export limité aux premières lignes : réduisez la période.");
      downloadCsv(`grand-livre-${account?.code ?? "tous"}-${filters.from}-${filters.to}.csv`, toCsv(LINES_CSV_HEADER, linesCsvRows(all.lines)));
    } catch (error) {
      notify.error("Export impossible", error instanceof Error ? error.message : undefined);
    } finally {
      setExporting(false);
    }
  };

  const showUnmatched = () => {
    setTab("entries");
    patch({ lettering: "open" });
  };
  const headerMatch = () => {
    if (lettering.summary.canMatch) {
      lettering.submit();
      return;
    }
    showUnmatched();
    notify.info("Cochez au moins deux lignes d’un même tiers dont les débits égalent les crédits.");
  };
  const showDebtors = () => {
    if (tenantAccount === undefined) return;
    setTab("entries");
    patch({ account: tenantAccount.id, debtorsOnly: true });
  };

  const tokens = [
    ...(account === undefined ? [] : [{ id: "account", label: "Compte", value: `${account.code} ${account.label}`, onRemove: () => { patch({ account: ALL }); } }]),
    ...(filters.from === "" && filters.to === "" ? [] : [{ id: "period", label: "Période", value: periodText(filters.from, filters.to), onRemove: () => { patch({ from: "", to: "" }); } }]),
    ...(filters.party === "" ? [] : [{ id: "party", label: "Tiers", value: nameOf(filters.party), onRemove: () => { patch({ party: "" }); } }]),
    ...(filters.journals.length === 0 ? [] : [{ id: "journals", label: "Journal", value: filters.journals.map((journal) => JOURNAL_LABELS[journal]).join(", "), onRemove: () => { patch({ journals: [] }); } }]),
    ...(filters.debtorsOnly ? [{ id: "debtors", label: "Solde", value: "débiteur seulement", onRemove: () => { patch({ debtorsOnly: false }); } }] : []),
    { id: "lettering", label: "Lettrage", value: filters.lettering === "all" ? "toutes" : filters.lettering === "open" ? "non lettrées" : "lettrées", onRemove: () => { patch({ lettering: "all" }); } },
  ];
  const monthStart = `${yearMonth(today)}-01`;
  const first = data === undefined || data.total === 0 ? 0 : (data.page - 1) * data.perPage + 1;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Comptabilité", href: comptabilitePaths.accounts }, { label: "Grand livre" }]}
        title="Grand livre"
        subtitle="Toutes les écritures par compte, avec le solde au jour le jour. Filtrez les comptes débiteurs pour retrouver chaque dette locataire et son origine."
        actions={
          <>
            <LinkButton href={comptabilitePaths.entries}>
              <Icon icon={ScrollText} />
              Écritures
            </LinkButton>
            <Button variant="secondary" loading={exporting} disabled={data === undefined || data.total === 0} onClick={() => { void exportCsv(); }}>
              <Icon icon={Download} />
              Exporter (CSV)
            </Button>
            <Button loading={lettering.pending} onClick={headerMatch}>
              <Icon icon={Link2} />
              Lettrer
            </Button>
          </>
        }
      />
      <LedgerKpis currency={currency} debtorsSelected={filters.debtorsOnly} onDebtors={showDebtors} onUnmatched={showUnmatched} />
      {balances.isError ? <QueryFailure error={balances.error} label="Le plan comptable" onRetry={balances.refetch} /> : null}
      <div className="grid min-w-0 gap-3 lg:grid-cols-[260px_minmax(0,1fr)]">
        <AccountsSidePanel
          accounts={accounts ?? []}
          currency={currency}
          selected={accountId}
          party={filters.party}
          parties={parties.data}
          partiesError={parties.isError}
          onAccount={(id) => { patch({ account: id }); }}
          onParty={(party) => { patch({ party }); }}
        />
        <ListCard aria-label="Écritures du grand livre">
          <ListTabs
            label="Vues du grand livre"
            value={tab}
            onValueChange={(next) => {
              if (next === "aging") router.push(agenceRoutes.balanceAgee);
              else setTab(next);
            }}
            tabs={[
              { value: "entries", label: "Écritures", count: data?.total },
              { value: "balance", label: "Balance des comptes" },
              { value: "aging", label: "Balance âgée" },
            ]}
            end={<SavedViews screen="grand-livre" filters={savedLineFilters(filters)} onApply={(saved) => { setFilters(readLineFilters(saved)); setPage(1); selection.clear(); }} />}
          >
            <FilterBar summary={data === undefined ? undefined : `${String(data.total)} ${data.total > 1 ? "écritures" : "écriture"}`} end={<ColumnsMenu columns={GRID_COLUMNS} visible={columns} onChange={setColumns} />}>
              <LineFilterBar
                filters={filters}
                patch={patch}
                searchLabel="Rechercher dans le grand livre"
                currency={currency}
                currencies={currenciesOf(accounts)}
                debtors={accountId !== ""}
                before={<AccountFilter accounts={accounts ?? []} selected={accountId} onSelect={(id) => { patch({ account: id === "" ? ALL : id }); }} />}
                after={<PartyFilter account={accountId} parties={parties.data} selected={filters.party} onSelect={(party) => { patch({ party }); }} />}
              />
            </FilterBar>
            <FilterTokens tokens={tokens} onClearAll={() => { patch({ ...readLineFilters({}), account: ALL, currency: filters.currency }); }} />
            <div role="group" aria-label="Raccourcis" className="flex flex-wrap gap-2 px-4 py-2">
              <Chip pressed={filters.debtorsOnly} onClick={() => { if (filters.debtorsOnly) patch({ debtorsOnly: false }); else showDebtors(); }}>
                Comptes débiteurs (dettes)
              </Chip>
              <Chip pressed={filters.lettering === "open"} onClick={() => { patch({ lettering: filters.lettering === "open" ? "all" : "open" }); }}>
                Non lettrées
              </Chip>
              <Chip pressed={filters.from === monthStart && filters.to === today} onClick={() => { patch({ from: monthStart, to: today }); }}>
                Mouvements du mois
              </Chip>
              <Link href={agenceRoutes.banque} className="inline-flex h-7 items-center rounded-full border border-line px-2.5 text-caption font-medium text-fg-muted hover:bg-muted">
                Écarts de rapprochement
              </Link>
            </div>
            {invalid === undefined ? null : <p role="alert" className="px-4 py-2 text-body text-fg-danger">{invalid}</p>}
            <LetteringBar lettering={lettering} onClear={selection.clear} />
            {tab === "balance" ? (
              trial.isError ? (
                <QueryFailure error={trial.error} label="La balance des comptes" onRetry={trial.refetch} />
              ) : trial.data === undefined ? (
                <LoadingPanel label="La balance des comptes" />
              ) : (
                <TrialBalanceTable accounts={trial.data} currency={currency} />
              )
            ) : lines.isError ? (
              <QueryFailure error={lines.error} label="Le grand livre" onRetry={lines.refetch} />
            ) : data === undefined ? (
              invalid === undefined ? <LoadingPanel label="Le grand livre" /> : null
            ) : data.lines.length === 0 ? (
              <EmptyState icon={BookOpen} title={narrowed ? "Aucune ligne ne correspond aux filtres" : "Aucune écriture sur la période"} description={narrowed ? "Élargissez la recherche ou retirez un filtre." : "Ce compte n’a aucun mouvement entre ces deux dates."} />
            ) : (
              <JournalTable
                label={account === undefined ? "Grand livre, tous les comptes" : `Grand livre, ${account.label}`}
                columns={GRID_COLUMNS.filter((column) => columns.includes(column.value) && (accountId !== "" || column.value !== "balance")).map((column) => column.value).concat(accountId === "" ? ["account"] : [])}
                sections={sections}
                total={grandTotal}
                formatBalance={balanceOf}
                selection={selection}
                onUnmatch={lettering.askUnmatch}
              />
            )}
            {tab === "entries" && data !== undefined ? (
              <ListFooter
                summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + data.lines.length - 1)} sur ${String(data.total)}`}
                pageSize={perPage}
                onPageSizeChange={(size) => { setPerPage(size); setPage(1); selection.clear(); }}
                page={data.page}
                hasPrevious={data.page > 1}
                hasNext={data.page * data.perPage < data.total}
                onPrevious={() => { setPage(data.page - 1); selection.clear(); }}
                onNext={() => { setPage(data.page + 1); selection.clear(); }}
              />
            ) : null}
          </ListTabs>
        </ListCard>
      </div>
      {lettering.dialog}
    </>
  );
}
