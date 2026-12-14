"use client";

import { ColumnsMenu, EmptyState, FilterBar, FilterButton, FilterOptions, FilterTokens, ListCard, ListFooter, ListSearch, TextField } from "@eguardimmo/ui";
import type { ColumnOption, FilterToken } from "@eguardimmo/ui";
import { BookOpen, CalendarDays, Link2, ListFilter, SlidersHorizontal } from "lucide-react";
import { useState } from "react";
import { LinkButton } from "@/features/kit";
import { LoadingPanel, QueryFailure } from "@/features/org/QueryBoundary";
import { todayIso } from "@/features/org/today";
import { formatDate } from "@/features/shared/dates";
import { JOURNAL_LABELS } from "./labels";
import { LocataireCompteTable } from "./LocataireCompteTable";
import { filterLines, LETTERING_LABELS, MOVEMENT_LABELS, NO_ACCOUNT_FILTERS, SEARCH_IN } from "./locataireCompteView";
import type { AccountFilters, Lettering, Movement } from "./locataireCompteView";
import { comptabilitePaths } from "./paths";
import { JOURNALS } from "./schemas";
import { LEDGER_START, useTenantLedger } from "./useTenantLedger";

const COLUMNS: readonly ColumnOption[] = [
  { value: "date", label: "Date", locked: true },
  { value: "journal", label: "Journal" },
  { value: "reference", label: "Pièce" },
  { value: "label", label: "Libellé", locked: true },
  { value: "debit", label: "Débit" },
  { value: "credit", label: "Crédit" },
  { value: "balance", label: "Solde" },
  { value: "match", label: "Lettrage" },
];

const MOVEMENTS: readonly Movement[] = ["debit", "credit"];
const LETTERINGS: readonly Lettering[] = ["open", "matched"];

export function LocataireComptePanel({ partyId, currency = "EUR" }: { partyId: string; currency?: string }) {
  const [filters, setFilters] = useState<AccountFilters>(NO_ACCOUNT_FILTERS);
  const [from, setFrom] = useState("");
  const [to, setTo] = useState("");
  const [columns, setColumns] = useState<string[]>(() => COLUMNS.map((column) => column.value));
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(25);

  const period = { from: from || LEDGER_START, to: to || todayIso() };
  const inverted = period.from > period.to;
  const { accounts, missingAccount, ledger } = useTenantLedger(partyId, currency, period, !inverted);
  const [kept, setKept] = useState(ledger.data);
  if (ledger.data !== undefined && ledger.data !== kept) setKept(ledger.data);

  if (accounts.isError) return <QueryFailure error={accounts.error} label="Le compte du locataire" onRetry={accounts.refetch} />;
  if (missingAccount) {
    return <EmptyState icon={BookOpen} title="Aucun compte locataire" description="Le plan comptable de l’agence ne comporte pas de compte de créances locataires." />;
  }
  if (ledger.isError) return <QueryFailure error={ledger.error} label="Le compte du locataire" onRetry={ledger.refetch} />;
  const data = ledger.data ?? kept;
  if (data === undefined && !inverted) return <LoadingPanel label="Le compte du locataire" />;

  const set = (patch: Partial<AccountFilters>) => {
    setFilters({ ...filters, ...patch });
    setPage(1);
  };
  const changePeriod = (nextFrom: string, nextTo: string) => {
    setFrom(nextFrom);
    setTo(nextTo);
    setPage(1);
  };
  const group = data?.groups.at(0);
  const lines = group === undefined ? [] : filterLines(group.lines, filters);
  const pageCount = Math.max(1, Math.ceil(lines.length / pageSize));
  const current = Math.min(page, pageCount);
  const visible = lines.slice((current - 1) * pageSize, current * pageSize);
  const periodValue = from === "" && to === "" ? "depuis l’entrée" : `${from === "" ? "l’entrée" : formatDate(from)} au ${formatDate(period.to)}`;

  const tokens: FilterToken[] = [];
  if (from !== "" || to !== "") tokens.push({ id: "period", label: "Période", value: periodValue, onRemove: () => { changePeriod("", ""); } });
  if (filters.movement !== null) tokens.push({ id: "movement", label: "Mouvement", value: MOVEMENT_LABELS[filters.movement], onRemove: () => { set({ movement: null }); } });
  if (filters.lettering !== null) tokens.push({ id: "lettering", label: "Lettrage", value: LETTERING_LABELS[filters.lettering], onRemove: () => { set({ lettering: null }); } });
  if (filters.journal !== null) tokens.push({ id: "journal", label: "Journal", value: JOURNAL_LABELS[filters.journal], onRemove: () => { set({ journal: null }); } });

  return (
    <ListCard aria-label="Mouvements du compte">
      <FilterBar
        summary={`${String(lines.length)} mouvement${lines.length > 1 ? "s" : ""}`}
        end={
          <>
            <LinkButton href={comptabilitePaths.ledger} variant="ghost">
              Ouvrir dans le grand livre
            </LinkButton>
            <ColumnsMenu columns={COLUMNS} visible={columns} onChange={setColumns} />
          </>
        }
      >
        <ListSearch
          label="Rechercher un mouvement"
          placeholder="Libellé, pièce, montant…"
          value={filters.query}
          onChange={(query) => { set({ query }); }}
          fields={SEARCH_IN}
          field={filters.searchIn}
          onFieldChange={(field) => { set({ searchIn: SEARCH_IN.find((item) => item.value === field)?.value ?? "all" }); }}
        />
        <FilterButton label="Période" icon={CalendarDays} value={periodValue} onClear={from === "" && to === "" ? undefined : () => { changePeriod("", ""); }}>
          <TextField label="Du" type="date" placeholder="jj/mm/aaaa" min={LEDGER_START} value={from} onChange={(event) => { changePeriod(event.target.value, to); }} />
          <TextField
            label="Au"
            type="date"
            placeholder="jj/mm/aaaa"
            min={LEDGER_START}
            value={to}
            error={inverted ? "La date de fin précède la date de début." : undefined}
            onChange={(event) => { changePeriod(from, event.target.value); }}
          />
        </FilterButton>
        <FilterButton label="Mouvement" icon={ListFilter} value={filters.movement === null ? undefined : MOVEMENT_LABELS[filters.movement]} onClear={() => { set({ movement: null }); }}>
          <FilterOptions
            label="Mouvement"
            single
            options={MOVEMENTS.map((value) => ({ value, label: MOVEMENT_LABELS[value] }))}
            selected={filters.movement === null ? [] : [filters.movement]}
            onChange={(selected) => { set({ movement: MOVEMENTS.find((item) => item === selected[0]) ?? null }); }}
          />
        </FilterButton>
        <FilterButton label="Lettrage" icon={Link2} value={filters.lettering === null ? undefined : LETTERING_LABELS[filters.lettering]} onClear={() => { set({ lettering: null }); }}>
          <FilterOptions
            label="Lettrage"
            single
            options={LETTERINGS.map((value) => ({ value, label: LETTERING_LABELS[value] }))}
            selected={filters.lettering === null ? [] : [filters.lettering]}
            onChange={(selected) => { set({ lettering: LETTERINGS.find((item) => item === selected[0]) ?? null }); }}
          />
        </FilterButton>
        <FilterButton label="Plus de filtres" icon={SlidersHorizontal} value={filters.journal === null ? undefined : JOURNAL_LABELS[filters.journal]} onClear={() => { set({ journal: null }); }}>
          <FilterOptions
            label="Journal"
            single
            options={JOURNALS.map((value) => ({ value, label: JOURNAL_LABELS[value] }))}
            selected={filters.journal === null ? [] : [filters.journal]}
            onChange={(selected) => { set({ journal: JOURNALS.find((item) => item === selected[0]) ?? null }); }}
          />
        </FilterButton>
      </FilterBar>
      <FilterTokens
        tokens={tokens}
        onClearAll={() => {
          set(NO_ACCOUNT_FILTERS);
          changePeriod("", "");
        }}
      />
      {inverted ? (
        <EmptyState icon={BookOpen} title="Période invalide" description="La date de fin précède la date de début." />
      ) : data === undefined || group === undefined ? (
        <EmptyState icon={BookOpen} title="Aucun mouvement" description="Aucune écriture de ce locataire sur la période." />
      ) : (
        <>
          <LocataireCompteTable group={group} lines={visible} columns={columns} normalSide={data.account.normalSide} to={data.to} />
          {lines.length === 0 ? <p className="px-4 py-3 text-body text-fg-subtle">Aucun mouvement ne correspond aux filtres.</p> : null}
          <ListFooter
            summary={`Affichage de ${String(lines.length === 0 ? 0 : (current - 1) * pageSize + 1)} à ${String(Math.min(current * pageSize, lines.length))} sur ${String(lines.length)}`}
            pageSize={pageSize}
            onPageSizeChange={(size) => {
              setPageSize(size);
              setPage(1);
            }}
            page={current}
            hasPrevious={current > 1}
            hasNext={current < pageCount}
            onPrevious={() => { setPage(current - 1); }}
            onNext={() => { setPage(current + 1); }}
          />
        </>
      )}
    </ListCard>
  );
}
