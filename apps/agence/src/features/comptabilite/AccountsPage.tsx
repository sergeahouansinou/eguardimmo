"use client";

import { Alert, Button, EmptyState, Icon, Pagination, Select } from "@eguardimmo/ui";
import { BookOpen, Download, FileText, ScrollText } from "lucide-react";
import { useState } from "react";
import { SearchField } from "@/components/ui/SearchField";
import { DataTable, LinkButton, PageFrame, usePagination } from "@/features/kit";
import type { Column } from "@/features/kit";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { formatDate } from "@/features/shared/dates";
import { downloadCsv, toCsv } from "@/lib/csv";
import { ACCOUNTS_PAGE_SIZE, NO_ACCOUNT_FILTERS, accountsCsvRows, classOptions, filterAccounts, groupByClass } from "./accountsView";
import type { BalanceFilter } from "./accountsView";
import { useAccounts } from "./hooks";
import { accountRoleLabel } from "./labels";
import { balanceText } from "./ledgerView";
import { comptabilitePaths } from "./paths";
import type { Account } from "./schemas";

const BALANCE_OPTIONS: readonly { value: BalanceFilter; label: string }[] = [
  { value: "all", label: "Tous les soldes" },
  { value: "debit", label: "Débiteur" },
  { value: "credit", label: "Créditeur" },
  { value: "none", label: "Sans solde" },
];

function columns(date: string): readonly Column<Account>[] {
  return [
    { id: "code", header: "Compte", cell: (account) => <span className="tabular-nums">{account.code}</span> },
    { id: "label", header: "Intitulé", role: "title", cell: (account) => account.label },
    { id: "role", header: "Nature", cell: (account) => accountRoleLabel(account.role) },
    {
      id: "balance",
      header: `Solde au ${formatDate(date)}`,
      numeric: true,
      cell: (account) =>
        account.balances.length === 0 ? (
          <span className="text-fg-subtle">Aucun mouvement</span>
        ) : (
          <span className="flex flex-col items-end tabular-nums">
            {account.balances.map((balance) => (
              <span key={balance.currency}>{balanceText(balance, account.normalSide)}</span>
            ))}
          </span>
        ),
    },
  ];
}

export function AccountsPage() {
  const query = useAccounts();
  const [today] = useState(todayIso);
  const [filters, setFilters] = useState(NO_ACCOUNT_FILTERS);
  const accounts = query.data;
  const filtered = accounts === undefined ? [] : filterAccounts(accounts, filters);
  const pagination = usePagination(filtered, ACCOUNTS_PAGE_SIZE);
  const groups = groupByClass(pagination.slice);
  const tableColumns = columns(today);
  const filtering = filters.query.trim() !== "" || filters.classKey !== "all" || filters.balance !== "all";

  const change = (next: Partial<typeof filters>) => {
    setFilters((current) => ({ ...current, ...next }));
    pagination.setPage(1);
  };
  const exportCsv = () => {
    downloadCsv(`plan-comptable-${today}.csv`, toCsv(["Compte", "Intitulé", "Devise", "Solde", "Sens"], accountsCsvRows(filtered)));
  };

  return (
    <PageFrame
      crumbs={[{ label: "Finances" }, { label: "Comptabilité" }, { label: "Plan comptable" }]}
      title="Plan comptable"
      description="Les comptes utilisés par l’agence et le solde de chacun, dans le sens normal du compte."
      actions={
        <>
          <LinkButton href={comptabilitePaths.entries} variant="secondary">
            <Icon icon={ScrollText} />
            Écritures
          </LinkButton>
          <LinkButton href={comptabilitePaths.statement} variant="secondary">
            <Icon icon={FileText} />
            Relevé de compte
          </LinkButton>
          <Button variant="secondary" onClick={exportCsv} disabled={accounts === undefined || filtered.length === 0}>
            <Icon icon={Download} />
            Exporter
          </Button>
        </>
      }
    >
      <Alert tone="info" title="Lecture seule">
        Les écritures sont passées par les modules de gestion (loyers, banque, honoraires). Elles ne se modifient ni ne se suppriment : une erreur se corrige par une contre-passation.
      </Alert>
      {query.isError ? (
        <QueryFailure error={query.error} label="Le plan comptable" onRetry={query.refetch} />
      ) : accounts === undefined ? (
        <LoadingPanel label="Le plan comptable" />
      ) : accounts.length === 0 ? (
        <EmptyState icon={BookOpen} title="Aucun compte" description="Le plan comptable de l’agence n’a pas encore de compte." />
      ) : (
        <>
          <div className="flex flex-wrap items-end gap-2">
            <SearchField label="Rechercher un compte" placeholder="Numéro ou intitulé, ex. : 2000" value={filters.query} onChange={(event) => { change({ query: event.target.value }); }} className="w-full sm:w-72" />
            <Select label="Classe" placeholder="Toutes les classes" options={[{ value: "all", label: "Toutes les classes" }, ...classOptions(accounts)]} value={filters.classKey} onValueChange={(classKey) => { change({ classKey }); }} className="w-56" />
            <Select label="Solde" placeholder="Tous les soldes" options={BALANCE_OPTIONS.map((option) => ({ ...option }))} value={filters.balance} onValueChange={(value) => { change({ balance: BALANCE_OPTIONS.find((option) => option.value === value)?.value ?? "all" }); }} className="w-44" />
            {filtering ? (
              <Button variant="ghost" onClick={() => { setFilters(NO_ACCOUNT_FILTERS); pagination.setPage(1); }}>
                Tout effacer
              </Button>
            ) : null}
          </div>
          <p className="text-caption text-fg-subtle" aria-live="polite">
            {`${String(filtered.length)} ${filtered.length > 1 ? "comptes" : "compte"}`}
          </p>
          {filtered.length === 0 ? (
            <EmptyState icon={BookOpen} title="Aucun compte ne correspond" description="Élargissez la recherche ou effacez les filtres." />
          ) : (
            <div className="flex flex-col gap-4">
              {groups.map((group) => (
                <section key={group.key} aria-label={group.label} className="flex flex-col gap-2">
                  <h2 className="text-body font-medium text-fg">{group.label}</h2>
                  <DataTable caption={`Plan comptable, ${group.label}`} columns={tableColumns} rows={group.accounts} getRowId={(account) => account.id} />
                </section>
              ))}
              <Pagination page={pagination.page} pageSize={pagination.pageSize} total={pagination.total} onPageChange={pagination.setPage} label="Pagination du plan comptable" />
            </div>
          )}
        </>
      )}
    </PageFrame>
  );
}
