"use client";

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
  IconButton,
  ListCard,
  ListFooter,
  ListSearch,
  Menu,
  MenuContent,
  MenuItem,
  MenuTrigger,
  PageHeader,
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeaderCell,
  TableRow,
  TextField,
} from "@eguardimmo/ui";
import { BookOpen, CalendarDays, Download, FileText, FolderTree, MoreHorizontal, Scale, ScrollText } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { Fragment, useState } from "react";
import { LinkButton } from "@/features/kit";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { formatDate } from "@/features/shared/dates";
import { downloadCsv, toCsv } from "@/lib/csv";
import { matchesQuery } from "@/lib/text";
import { NO_ACCOUNT_FILTERS, accountsCsvRows, classOptions, filterAccounts, groupByClass } from "./accountsView";
import type { BalanceFilter } from "./accountsView";
import { useBalances } from "./api/hooks";
import { accountRoleLabel } from "./labels";
import { balanceText } from "./ledgerView";
import { comptabilitePaths } from "./paths";
import type { Account } from "./schemas";

const SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "code", label: "Numéro" },
  { value: "label", label: "Intitulé" },
] as const;

const BALANCES: readonly { value: Exclude<BalanceFilter, "all">; label: string }[] = [
  { value: "debit", label: "Débiteur" },
  { value: "credit", label: "Créditeur" },
  { value: "none", label: "Sans solde" },
];

const COLUMNS = [
  { value: "code", label: "Compte" },
  { value: "label", label: "Intitulé" },
  { value: "role", label: "Nature" },
  { value: "balance", label: "Solde" },
];

export function AccountsApiPage() {
  const router = useRouter();
  const [today] = useState(todayIso);
  const [date, setDate] = useState("");
  const asOf = date === "" ? today : date;
  const query = useBalances(asOf);
  const [filters, setFilters] = useState(NO_ACCOUNT_FILTERS);
  const [searchIn, setSearchIn] = useState<string>("all");
  const [columns, setColumns] = useState(() => COLUMNS.map((column) => column.value));
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);

  const accounts: readonly Account[] | undefined = query.data;
  const searched = (account: Account) => (searchIn === "all" ? true : matchesQuery(filters.query, searchIn === "code" ? account.code : account.label));
  const filtered = accounts === undefined ? [] : filterAccounts(accounts, filters).filter(searched);
  const current = Math.min(page, Math.max(1, Math.ceil(filtered.length / perPage)));
  const slice = filtered.slice((current - 1) * perPage, current * perPage);
  const classes = accounts === undefined ? [] : classOptions(accounts);
  const classLabel = classes.find((option) => option.value === filters.classKey)?.label;
  const balanceLabel = BALANCES.find((option) => option.value === filters.balance)?.label;
  const shown = (column: string) => columns.includes(column);
  const first = filtered.length === 0 ? 0 : (current - 1) * perPage + 1;

  const change = (next: Partial<typeof filters>) => {
    setFilters((previous) => ({ ...previous, ...next }));
    setPage(1);
  };
  const clearAll = () => {
    setFilters(NO_ACCOUNT_FILTERS);
    setDate("");
    setPage(1);
  };
  const exportCsv = () => {
    downloadCsv(`plan-comptable-${asOf}.csv`, toCsv(["Compte", "Intitulé", "Devise", "Solde", "Sens"], accountsCsvRows(filtered)));
  };
  const tokens = [
    ...(classLabel === undefined ? [] : [{ id: "class", label: "Classe", value: classLabel, onRemove: () => { change({ classKey: "all" }); } }]),
    ...(balanceLabel === undefined ? [] : [{ id: "balance", label: "Solde", value: balanceLabel, onRemove: () => { change({ balance: "all" }); } }]),
    ...(date === "" ? [] : [{ id: "date", label: "Solde au", value: formatDate(date), onRemove: () => { setDate(""); } }]),
  ];

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: "Comptabilité" }, { label: "Plan comptable" }]}
        title="Plan comptable"
        count={accounts?.length}
        subtitle="Les comptes utilisés par l’agence. Chaque locataire et chaque mandant a son sous-compte, créé automatiquement."
        actions={
          <>
            <LinkButton href={comptabilitePaths.entries}>
              <Icon icon={ScrollText} />
              Écritures
            </LinkButton>
            <LinkButton href={comptabilitePaths.statement}>
              <Icon icon={FileText} />
              Relevé de compte
            </LinkButton>
            <Button variant="secondary" disabled={filtered.length === 0} onClick={exportCsv}>
              <Icon icon={Download} />
              Exporter (CSV)
            </Button>
          </>
        }
      />
      <Alert tone="info" title="Lecture seule">
        Les écritures sont passées par les modules de gestion (loyers, banque, honoraires). Elles ne se modifient ni ne se suppriment : une erreur se corrige par une contre-passation.
      </Alert>
      <ListCard aria-label="Liste des comptes">
        <FilterBar summary={accounts === undefined ? undefined : `${String(filtered.length)} ${filtered.length > 1 ? "comptes" : "compte"}`} end={<ColumnsMenu columns={COLUMNS} visible={columns} onChange={setColumns} />}>
          <ListSearch label="Rechercher un compte" placeholder="Numéro ou intitulé…" value={filters.query} onChange={(value) => { change({ query: value }); }} fields={SEARCH_FIELDS} field={searchIn} onFieldChange={setSearchIn} />
          <FilterButton label="Classe" icon={FolderTree} {...(classLabel === undefined ? {} : { value: classLabel, onClear: () => { change({ classKey: "all" }); } })}>
            <FilterOptions label="Classe" options={classes} selected={classLabel === undefined ? [] : [filters.classKey]} onChange={(next) => { change({ classKey: next.at(-1) ?? "all" }); }} single />
          </FilterButton>
          <FilterButton label="Solde" icon={Scale} {...(balanceLabel === undefined ? {} : { value: balanceLabel, onClear: () => { change({ balance: "all" }); } })}>
            <FilterOptions label="Solde" options={BALANCES} selected={balanceLabel === undefined ? [] : [filters.balance]} onChange={(next) => { change({ balance: BALANCES.find((option) => option.value === next.at(-1))?.value ?? "all" }); }} single />
          </FilterButton>
          <FilterButton label="Plus de filtres" icon={CalendarDays} {...(date === "" ? {} : { count: 1, onClear: () => { setDate(""); } })}>
            <TextField label="Solde au" placeholder="AAAA-MM-JJ" type="date" value={asOf} onChange={(event) => { setDate(event.target.value); }} />
          </FilterButton>
        </FilterBar>
        <FilterTokens tokens={tokens} onClearAll={clearAll} />
        {query.isError ? (
          <QueryFailure error={query.error} label="Le plan comptable" onRetry={query.refetch} />
        ) : accounts === undefined ? (
          <LoadingPanel label="Le plan comptable" />
        ) : accounts.length === 0 ? (
          <EmptyState icon={BookOpen} title="Aucun compte" description="Le plan comptable de l’agence n’a pas encore de compte." />
        ) : filtered.length === 0 ? (
          <EmptyState icon={BookOpen} title="Aucun compte ne correspond" description="Élargissez la recherche ou effacez les filtres." />
        ) : (
          <Table density="list" aria-label="Plan comptable" scrollLabel="Tableau : plan comptable">
            <TableHead>
              <TableRow>
                {shown("code") ? <TableHeaderCell>Compte</TableHeaderCell> : null}
                {shown("label") ? <TableHeaderCell>Intitulé</TableHeaderCell> : null}
                {shown("role") ? <TableHeaderCell>Nature</TableHeaderCell> : null}
                {shown("balance") ? <TableHeaderCell numeric>{`Solde au ${formatDate(asOf)}`}</TableHeaderCell> : null}
                <TableHeaderCell>Actions</TableHeaderCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {groupByClass(slice).map((group) => (
                <Fragment key={group.key}>
                  <TableRow>
                    <TableCell colSpan={columns.length + 1} strong className="bg-page">
                      {group.label}
                    </TableCell>
                  </TableRow>
                  {group.accounts.map((account) => (
                    <TableRow key={account.id}>
                      {shown("code") ? <TableCell className="tabular-nums">{account.code}</TableCell> : null}
                      {shown("label") ? <TableCell strong>{account.label}</TableCell> : null}
                      {shown("role") ? <TableCell>{accountRoleLabel(account.role)}</TableCell> : null}
                      {shown("balance") ? (
                        <TableCell numeric>
                          {account.balances.length === 0 ? (
                            <span className="text-fg-subtle">Aucun mouvement</span>
                          ) : (
                            account.balances.map((balance) => (
                              <span key={balance.currency} className="block">
                                {balanceText(balance, account.normalSide)}
                              </span>
                            ))
                          )}
                        </TableCell>
                      ) : null}
                      <TableCell>
                        <Menu>
                          <MenuTrigger asChild>
                            <IconButton label={`Plus d’actions pour le compte ${account.code}`} icon={MoreHorizontal} />
                          </MenuTrigger>
                          <MenuContent width="md">
                            <MenuItem onSelect={() => { router.push(`${comptabilitePaths.ledger}?compte=${encodeURIComponent(account.id)}`); }}>Voir au grand livre</MenuItem>
                            <MenuItem onSelect={() => { router.push(`${comptabilitePaths.entries}?compte=${encodeURIComponent(account.id)}`); }}>Voir les écritures</MenuItem>
                          </MenuContent>
                        </Menu>
                      </TableCell>
                    </TableRow>
                  ))}
                </Fragment>
              ))}
            </TableBody>
          </Table>
        )}
        {accounts === undefined ? null : (
          <ListFooter
            summary={`Affichage de ${String(first)} à ${String(first === 0 ? 0 : first + slice.length - 1)} sur ${String(filtered.length)}`}
            pageSize={perPage}
            onPageSizeChange={(size) => { setPerPage(size); setPage(1); }}
            page={current}
            hasPrevious={current > 1}
            hasNext={current * perPage < filtered.length}
            onPrevious={() => { setPage(current - 1); }}
            onNext={() => { setPage(current + 1); }}
          />
        )}
      </ListCard>
    </>
  );
}
