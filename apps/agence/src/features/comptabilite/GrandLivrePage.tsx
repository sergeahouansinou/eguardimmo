"use client";

import { Alert, Button, Checkbox, ConfirmDialog, EmptyState, Icon, Pagination, Select, TextField } from "@eguardimmo/ui";
import { BookOpen, Download, ListTree, Scale, ScrollText } from "lucide-react";
import { useState } from "react";
import { SearchField } from "@/components/ui/SearchField";
import { agenceRoutes } from "@/espace/routes";
import { Kpi, KpiGrid, LinkButton, PageFrame, useNotify } from "@/features/kit";
import { formatMoney } from "@/features/org/format";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { downloadCsv, toCsv } from "@/lib/csv";
import { trackedBalances } from "./accountsView";
import { useAccounts, useLedger, useMatchLines, useUnmatch } from "./hooks";
import { JOURNAL_LABELS } from "./labels";
import { LedgerGroupTable } from "./LedgerGroupTable";
import type { Ledger, LedgerInput } from "./ledgerSchemas";
import { LedgerSelectionBar } from "./LedgerSelectionBar";
import { LEDGER_PAGE_SIZE, NO_FILTERS, balanceText, filterLedger, hasActiveFilters, ledgerCsvRows, pageGroups, summarizeSelection, totalLines } from "./ledgerView";
import type { LedgerFilters, LetteringFilter } from "./ledgerView";
import { comptabilitePaths } from "./paths";
import { JOURNALS } from "./schemas";
import { defaultPeriod } from "./statementForm";

const CURRENCIES = ["EUR", "XOF"] as const;
const LETTERING_OPTIONS: readonly { value: LetteringFilter; label: string }[] = [
  { value: "all", label: "Toutes" },
  { value: "open", label: "Non lettrées" },
  { value: "matched", label: "Lettrées" },
];
const JOURNAL_OPTIONS = [{ value: "", label: "Tous les journaux" }, ...JOURNALS.map((journal) => ({ value: journal, label: JOURNAL_LABELS[journal] }))];

function openLines(ledger: Ledger): number {
  return ledger.groups.reduce((sum, group) => sum + group.lines.filter((line) => line.match === null).length, 0);
}

export function GrandLivrePage() {
  const notify = useNotify();
  const accounts = useAccounts();
  const [period] = useState(() => defaultPeriod(todayIso()));
  const [accountId, setAccountId] = useState("");
  const [currency, setCurrency] = useState<string>("EUR");
  const [from, setFrom] = useState(period.from);
  const [to, setTo] = useState(period.to);
  const [filters, setFilters] = useState<LedgerFilters>(NO_FILTERS);
  const [page, setPage] = useState(1);
  const [selected, setSelected] = useState<ReadonlySet<string>>(new Set());
  const [unmatchTarget, setUnmatchTarget] = useState<{ id: string; code: string } | null>(null);

  const effectiveAccount = accountId !== "" ? accountId : (accounts.data?.find((account) => account.role === "tenant_receivable")?.id ?? accounts.data?.[0]?.id ?? "");
  const valid = from !== "" && to !== "" && to >= from;
  const input: LedgerInput | null = effectiveAccount !== "" && valid ? { account: effectiveAccount, currency, from, to } : null;
  const ledger = useLedger(input);
  const match = useMatchLines();
  const unmatch = useUnmatch();

  const resetView = () => {
    setPage(1);
    setSelected(new Set());
  };
  const changeFilters = (next: Partial<LedgerFilters>) => {
    setFilters((current) => ({ ...current, ...next }));
    setPage(1);
  };

  const data = ledger.data;
  const tracked = accounts.data === undefined ? [] : trackedBalances(accounts.data, currency);
  const groups = data === undefined ? [] : filterLedger(data, filters);
  const shown = pageGroups(groups, page);
  const summary = data === undefined ? null : summarizeSelection(data, selected);

  const toggle = (id: string) => {
    setSelected((current) => {
      const next = new Set(current);
      if (!next.delete(id)) next.add(id);
      return next;
    });
  };
  const toggleAll = (ids: readonly string[], selectAll: boolean) => {
    setSelected((current) => {
      const next = new Set(current);
      for (const id of ids) {
        if (selectAll) next.add(id);
        else next.delete(id);
      }
      return next;
    });
  };

  const submitMatch = () => {
    match.mutate([...selected], {
      onSuccess: (result) => {
        notify.success(`Lignes lettrées sous le code ${result.code}.`);
        setSelected(new Set());
      },
      onError: (error) => {
        notify.error(error.message);
      },
    });
  };
  const confirmUnmatch = () => {
    if (unmatchTarget === null) return;
    unmatch.mutate(unmatchTarget.id, {
      onSuccess: () => {
        notify.success(`Lettrage ${unmatchTarget.code} supprimé.`);
        setUnmatchTarget(null);
      },
      onError: (error) => {
        notify.error(error.message);
        setUnmatchTarget(null);
      },
    });
  };
  const exportCsv = () => {
    if (data === undefined) return;
    downloadCsv(
      `grand-livre-${data.account.code}-${data.from}-${data.to}.csv`,
      toCsv(["Tiers", "Date", "Journal", "Pièce", "Libellé", "Débit", "Crédit", "Solde", "Lettrage"], ledgerCsvRows(data, groups)),
    );
  };

  return (
    <PageFrame
      crumbs={[{ label: "Finances" }, { label: "Comptabilité", href: comptabilitePaths.accounts }, { label: "Grand livre" }]}
      title="Grand livre"
      description="Toutes les écritures d’un compte, tiers par tiers, avec le solde au fil des écritures. Lettrez un règlement avec l’appel qu’il solde."
      actions={
        <>
          <LinkButton href={agenceRoutes.balanceAgee} variant="secondary">
            <Icon icon={Scale} />
            Balance âgée
          </LinkButton>
          <LinkButton href={comptabilitePaths.accounts} variant="secondary">
            <Icon icon={ListTree} />
            Plan comptable
          </LinkButton>
          <LinkButton href={comptabilitePaths.entries} variant="secondary">
            <Icon icon={ScrollText} />
            Écritures
          </LinkButton>
          <Button variant="secondary" onClick={exportCsv} disabled={data === undefined || groups.length === 0}>
            <Icon icon={Download} />
            Exporter
          </Button>
        </>
      }
    >
      {accounts.isError ? <QueryFailure error={accounts.error} label="Le plan comptable" onRetry={accounts.refetch} /> : null}
      {tracked.length > 0 ? (
        <KpiGrid columns={3}>
          {tracked.map((item) => (
            <Kpi key={item.role} label={item.label} value={balanceText(item.value, item.normalSide)} hint={item.hint} />
          ))}
        </KpiGrid>
      ) : null}
      <form aria-label="Critères du grand livre" noValidate onSubmit={(event) => { event.preventDefault(); }} className="grid gap-2 sm:grid-cols-2 lg:grid-cols-[minmax(0,2fr)_minmax(0,1fr)_minmax(0,1fr)_minmax(0,1fr)]">
        <Select
          label="Compte"
          placeholder={accounts.data === undefined ? "Chargement des comptes" : "Choisir un compte"}
          options={(accounts.data ?? []).map((account) => ({ value: account.id, label: `${account.code} · ${account.label}` }))}
          value={effectiveAccount}
          onValueChange={(value) => { setAccountId(value); resetView(); }}
          searchable
          searchPlaceholder="Rechercher un compte"
          disabled={accounts.data === undefined}
        />
        <Select label="Devise" placeholder="Devise" options={CURRENCIES.map((code) => ({ value: code, label: code }))} value={currency} onValueChange={(value) => { setCurrency(value); resetView(); }} />
        <TextField label="Du" placeholder="AAAA-MM-JJ" type="date" value={from} onChange={(event) => { setFrom(event.target.value); resetView(); }} />
        <TextField label="Au" placeholder="AAAA-MM-JJ" type="date" value={to} error={from !== "" && to !== "" && to < from ? "La date de fin précède la date de début." : undefined} onChange={(event) => { setTo(event.target.value); resetView(); }} />
      </form>

      {input === null ? (
        <Alert tone="info">Choisissez un compte et une période pour afficher le grand livre.</Alert>
      ) : ledger.isError ? (
        <QueryFailure error={ledger.error} label="Le grand livre" onRetry={ledger.refetch} />
      ) : data === undefined ? (
        <LoadingPanel label="Le grand livre" />
      ) : (
        <>
          <KpiGrid columns={4}>
            <Kpi label={`Solde de ${data.account.label}`} value={balanceText(data.closing, data.account.normalSide)} hint={`Ouverture : ${balanceText(data.opening, data.account.normalSide)}`} />
            <Kpi label="Total des débits" value={formatMoney(data.debit)} hint="sur la période" />
            <Kpi label="Total des crédits" value={formatMoney(data.credit)} hint="sur la période" />
            <Kpi label="Lignes non lettrées" value={String(openLines(data))} hint={`${String(data.groups.length)} tiers concernés`} />
          </KpiGrid>
          <div className="flex flex-wrap items-end gap-2">
            <SearchField label="Rechercher dans le grand livre" placeholder="Libellé, pièce, montant ou tiers, ex. : Roux" value={filters.query} onChange={(event) => { changeFilters({ query: event.target.value }); }} className="w-full sm:w-80" />
            <Select label="Journal" placeholder="Tous les journaux" options={JOURNAL_OPTIONS} value={filters.journal} onValueChange={(value) => { changeFilters({ journal: JOURNALS.find((journal) => journal === value) ?? "" }); }} className="w-48" />
            <Select label="Lettrage" placeholder="Toutes" options={LETTERING_OPTIONS.map((option) => ({ ...option }))} value={filters.lettering} onValueChange={(value) => { changeFilters({ lettering: LETTERING_OPTIONS.find((option) => option.value === value)?.value ?? "all" }); }} className="w-40" />
            <Checkbox label="Tiers avec un solde seulement" checked={filters.withBalanceOnly} onChange={(event) => { changeFilters({ withBalanceOnly: event.target.checked }); }} />
            {hasActiveFilters(filters) ? (
              <Button variant="ghost" onClick={() => { setFilters(NO_FILTERS); setPage(1); }}>
                Tout effacer
              </Button>
            ) : null}
          </div>
          {groups.length === 0 ? (
            <EmptyState icon={BookOpen} title={hasActiveFilters(filters) ? "Aucune ligne ne correspond aux filtres" : "Aucune écriture sur la période"} description={hasActiveFilters(filters) ? "Élargissez la recherche ou effacez les filtres." : "Ce compte n’a aucun mouvement entre ces deux dates."} />
          ) : (
            <div className="flex flex-col gap-4">
              {shown.map(({ group, lines, complete }) => (
                <LedgerGroupTable key={group.party?.id ?? "sans-tiers"} group={group} lines={lines} complete={complete} normalSide={data.account.normalSide} selection={{ selected, onToggle: toggle, onToggleAll: toggleAll }} onUnmatch={setUnmatchTarget} />
              ))}
              <Pagination page={page} pageSize={LEDGER_PAGE_SIZE} total={totalLines(groups)} onPageChange={setPage} label="Pagination du grand livre" />
            </div>
          )}
          {summary !== null && summary.count > 0 ? <LedgerSelectionBar summary={summary} loading={match.isPending} onMatch={submitMatch} onClear={() => { setSelected(new Set()); }} /> : null}
        </>
      )}
      <ConfirmDialog
        open={unmatchTarget !== null}
        onOpenChange={(open) => { if (!open) setUnmatchTarget(null); }}
        title={`Délettrer ${unmatchTarget?.code ?? ""}`}
        description="Les lignes redeviennent non lettrées. Aucune écriture comptable n’est modifiée."
        confirmLabel="Délettrer"
        tone="danger"
        loading={unmatch.isPending}
        onConfirm={confirmUnmatch}
      />
    </PageFrame>
  );
}
