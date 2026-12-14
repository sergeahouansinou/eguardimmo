"use client";

import { SavedViews } from "@eguardimmo/shell";
import {
  Button,
  ColumnsMenu,
  EmptyState,
  FilterBar,
  FilterButton,
  FilterTokens,
  Icon,
  IconButton,
  ListCard,
  ListFooter,
  ListTabs,
  Menu,
  MenuContent,
  MenuItem,
  MenuTrigger,
  PageHeader,
  Select,
  useSelection,
} from "@eguardimmo/ui";
import { Download, FileText, MoreHorizontal, ScrollText } from "lucide-react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useState } from "react";
import { LinkButton, useNotify } from "@/features/kit";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { downloadCsv, toCsv } from "@/lib/csv";
import { useDebounced } from "../portefeuille/api/listState";
import { useApiLeases, useBalances, useLedgerApi, useLines, useParties } from "./api/hooks";
import type { JournalLine } from "./api/schemas";
import { JournalTable, LINE_COLUMNS } from "./JournalTable";
import { JOURNAL_LABELS } from "./labels";
import { AccountFilter, LetteringFilter, PartyFilter } from "./LedgerFilters";
import { LetteringBar, useLettering } from "./lettering";
import { LINES_CSV_HEADER, collectLines, linesCsvRows } from "./lineExport";
import { LineFilterBar, periodText } from "./LineFilterBar";
import { currenciesOf, defaultCurrency, linesQuery, periodError, readLineFilters, savedLineFilters } from "./lineFilters";
import type { LineFilters } from "./lineFilters";
import { comptabilitePaths, entryHref, statementHref } from "./paths";
import { JOURNALS } from "./schemas";
import type { Journal } from "./schemas";

const GROUPS: readonly { value: string; label: string; journals: readonly Journal[] }[] = [
  { value: "all", label: "Toutes", journals: JOURNALS },
  { value: "sales", label: "Ventes", journals: ["rent"] },
  { value: "bank", label: "Banque", journals: ["bank"] },
  { value: "purchases", label: "Achats", journals: ["purchases"] },
  { value: "misc", label: "Opérations diverses", journals: ["fees", "deposits", "recovery", "adjustments"] },
];
const GRID_COLUMNS = LINE_COLUMNS.filter((column) => column.value !== "balance");

const groupOf = (value: unknown) => GROUPS.find((group) => group.value === value) ?? GROUPS[0];

export function EntriesApiPage() {
  const router = useRouter();
  const notify = useNotify();
  const api = useLedgerApi();
  const params = useSearchParams();
  const [today] = useState(todayIso);
  const [initial] = useState((): LineFilters => ({ ...readLineFilters({}), lease: params.get("bail") ?? "", account: params.get("compte") ?? "" }));
  const [filters, setFilters] = useState(initial);
  const [tab, setTab] = useState("all");
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState<string[]>(() => GRID_COLUMNS.map((column) => column.value));
  const [exporting, setExporting] = useState(false);
  const search = useDebounced(filters.q);
  const balances = useBalances(today);
  const leases = useApiLeases();

  const group = groupOf(tab);
  const groupJournals = group?.journals ?? JOURNALS;
  const accounts = balances.data;
  const currency = filters.currency === "" ? defaultCurrency(accounts) : filters.currency;
  const invalid = periodError(filters.from, filters.to);
  const chosen = filters.journals.filter((journal) => groupJournals.includes(journal));
  const journals = chosen.length > 0 ? chosen : group?.value === "all" ? [] : groupJournals;
  const queryFor = (pageNumber: number, size: number, q: string) => linesQuery({ ...filters, journals: [...journals] }, { currency, search: q, page: pageNumber, perPage: size });
  const lines = useLines(accounts === undefined && !balances.isError ? null : queryFor(page, perPage, search));
  const parties = useParties(filters.account === "" ? null : filters.account, currency, filters.to || today);

  const data = lines.data;
  const selection = useSelection(data?.lines.map((line) => line.id) ?? []);
  const selected = data?.lines.filter((line) => selection.isSelected(line.id)) ?? [];
  const lettering = useLettering(selected, selection.clear);
  const counts = data?.journals;
  const countOf = (list: readonly Journal[]) => (counts === undefined ? undefined : list.reduce((sum, journal) => sum + (counts[journal] ?? 0), 0));

  const patch = (changes: Partial<LineFilters>) => {
    setFilters((current) => ({ ...current, ...changes, ...(changes.account === undefined || changes.account === current.account ? {} : { party: "" }) }));
    setPage(1);
    selection.clear();
  };
  const reset = () => {
    setTab("all");
    patch(readLineFilters({}));
  };

  const csv = (rows: readonly JournalLine[]) => { downloadCsv("ecritures.csv", toCsv(LINES_CSV_HEADER, linesCsvRows(rows))); };
  const exportAll = async () => {
    setExporting(true);
    try {
      const all = await collectLines((pageNumber, size) => api.lines(queryFor(pageNumber, size, filters.q)));
      if (all.truncated) notify.warning("Export limité aux premières lignes : réduisez la période.");
      csv(all.lines);
    } catch (error) {
      notify.error("Export impossible", error instanceof Error ? error.message : undefined);
    } finally {
      setExporting(false);
    }
  };

  const lease = (leaseId: string | null) =>
    leaseId === null ? null : <MenuItem onSelect={() => { router.push(statementHref(leaseId)); }}>Voir le relevé du bail</MenuItem>;

  const leaseLabel = leases.data?.find((lease) => lease.id === filters.lease)?.label ?? "Bail choisi";
  const account = accounts?.find((candidate) => candidate.id === filters.account);
  const partyName = parties.data?.items.find((item) => item.party.id === filters.party)?.party.name ?? "Tiers choisi";
  const tokens = [
    ...(filters.from === "" && filters.to === "" ? [] : [{ id: "period", label: "Période", value: periodText(filters.from, filters.to), onRemove: () => { patch({ from: "", to: "" }); } }]),
    ...(chosen.length === 0 ? [] : [{ id: "journals", label: "Journal", value: chosen.map((journal) => JOURNAL_LABELS[journal]).join(", "), onRemove: () => { patch({ journals: [] }); } }]),
    ...(account === undefined ? [] : [{ id: "account", label: "Compte", value: `${account.code} ${account.label}`, onRemove: () => { patch({ account: "" }); } }]),
    ...(filters.party === "" ? [] : [{ id: "party", label: "Tiers", value: partyName, onRemove: () => { patch({ party: "" }); } }]),
    ...(filters.lease === "" ? [] : [{ id: "lease", label: "Bail", value: leaseLabel, onRemove: () => { patch({ lease: "" }); } }]),
  ];
  const narrowed = tokens.length > 0 || tab !== "all" || search !== "" || filters.lettering !== "all" || filters.side !== "" || filters.amountMin !== "" || filters.amountMax !== "";
  const first = data === undefined || data.total === 0 ? 0 : (data.page - 1) * data.perPage + 1;

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Comptabilité", href: comptabilitePaths.accounts }, { label: "Écritures" }]}
        title="Écritures"
        count={countOf(JOURNALS)}
        subtitle="Toutes les écritures passées par journal. Les encaissements, honoraires et reversements s’y écrivent seuls."
        actions={
          <>
            <LinkButton href={comptabilitePaths.statement}>
              <Icon icon={FileText} />
              Relevé de compte
            </LinkButton>
            <Button variant="secondary" loading={exporting} disabled={data === undefined || data.total === 0} onClick={() => { void exportAll(); }}>
              <Icon icon={Download} />
              Exporter (CSV)
            </Button>
          </>
        }
      />
      <ListCard aria-label="Liste des écritures">
        <ListTabs
          label="Journaux"
          value={tab}
          onValueChange={(next) => { setTab(next); patch({ journals: [] }); }}
          tabs={GROUPS.map((item) => ({ value: item.value, label: item.label, count: countOf(item.journals) }))}
          end={<SavedViews screen="ecritures" filters={{ ...savedLineFilters(filters), group: tab }} onApply={(saved) => { setFilters(readLineFilters(saved)); setTab(groupOf(saved.group)?.value ?? "all"); setPage(1); selection.clear(); }} />}
        >
          <FilterBar summary={data === undefined ? undefined : `${String(data.total)} ${data.total > 1 ? "résultats" : "résultat"}`} end={<ColumnsMenu columns={GRID_COLUMNS} visible={columns} onChange={setColumns} />}>
            <LineFilterBar
              filters={filters}
              patch={patch}
              searchLabel="Rechercher dans les écritures"
              currency={currency}
              currencies={currenciesOf(accounts)}
              journals={groupJournals}
              letteringApart
              after={
                <>
                  <AccountFilter accounts={accounts ?? []} selected={filters.account} onSelect={(id) => { patch({ account: id }); }} />
                  <PartyFilter account={filters.account} parties={parties.data} selected={filters.party} onSelect={(party) => { patch({ party }); }} />
                  <FilterButton label="Bail" icon={FileText} {...(filters.lease === "" ? {} : { value: leaseLabel, onClear: () => { patch({ lease: "" }); } })}>
                    <Select label="Bail" placeholder="Tous les baux" options={(leases.data ?? []).map((lease) => ({ value: lease.id, label: lease.label }))} value={filters.lease} onValueChange={(lease) => { patch({ lease }); }} searchable searchPlaceholder="Rechercher un bail" disabled={leases.data === undefined} />
                  </FilterButton>
                  <LetteringFilter value={filters.lettering} onChange={(value) => { patch({ lettering: value }); }} />
                </>
              }
            />
          </FilterBar>
          <FilterTokens tokens={tokens} onClearAll={reset} />
          {invalid === undefined ? null : <p role="alert" className="px-4 py-2 text-body text-fg-danger">{invalid}</p>}
          {leases.isError ? <QueryFailure error={leases.error} label="La liste des baux" onRetry={leases.refetch} /> : null}
          {balances.isError ? <QueryFailure error={balances.error} label="Le plan comptable" onRetry={balances.refetch} /> : null}
          <LetteringBar lettering={lettering} onClear={selection.clear}>
            <Button variant="nav" size="sm" onClick={() => { csv(selected); }}>
              <Icon icon={Download} />
              Exporter la sélection
            </Button>
          </LetteringBar>
          {lines.isError ? (
            <QueryFailure error={lines.error} label="Les écritures" onRetry={lines.refetch} />
          ) : data === undefined ? (
            <LoadingPanel label="Les écritures" />
          ) : data.lines.length === 0 ? (
            <EmptyState
              icon={ScrollText}
              title={narrowed ? "Aucune écriture pour ces filtres" : "Aucune écriture"}
              description={narrowed ? "Élargissez la période ou changez de journal." : "Les écritures apparaîtront ici dès que les modules de gestion en passeront."}
            >
              {narrowed ? (
                <Button variant="secondary" onClick={reset}>
                  Réinitialiser les filtres
                </Button>
              ) : null}
            </EmptyState>
          ) : (
            <JournalTable
              label="Écritures"
              columns={GRID_COLUMNS.filter((column) => columns.includes(column.value)).map((column) => column.value)}
              sections={[{ key: "lines", lines: data.lines }]}
              total={{ label: "Total", debit: data.debit, credit: data.credit }}
              selection={selection}
              onUnmatch={lettering.askUnmatch}
              actions={(line) => (
                <Menu>
                  <MenuTrigger asChild>
                    <IconButton label={`Plus d’actions pour ${line.reference}, ${line.label}`} icon={MoreHorizontal} />
                  </MenuTrigger>
                  <MenuContent width="md">
                    <MenuItem onSelect={() => { router.push(entryHref(line.entryId)); }}>Voir l’écriture</MenuItem>
                    <MenuItem onSelect={() => { router.push(`${comptabilitePaths.ledger}?compte=${encodeURIComponent(line.account.id)}`); }}>Voir le compte au grand livre</MenuItem>
                    {lease(line.leaseId)}
                  </MenuContent>
                </Menu>
              )}
            />
          )}
          {data === undefined ? null : (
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
          )}
        </ListTabs>
      </ListCard>
      {lettering.dialog}
    </>
  );
}
