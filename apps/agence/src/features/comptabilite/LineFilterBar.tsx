"use client";

import { DateRangeField, FilterButton, FilterOptions, ListSearch, TextField } from "@eguardimmo/ui";
import { Banknote, BookOpen, CalendarDays, SlidersHorizontal } from "lucide-react";
import type { ReactNode } from "react";
import { formatDate } from "@/features/shared/dates";
import { LINE_SEARCH_FIELDS, journalOptions, periodError, readLineFilters } from "./lineFilters";
import type { LineFilters } from "./lineFilters";
import { JOURNALS } from "./schemas";
import type { Journal } from "./schemas";

const SIDES = [
  { value: "debit", label: "Débit" },
  { value: "credit", label: "Crédit" },
];

export function periodText(from: string, to: string): string {
  if (from !== "" && to !== "") return `${formatDate(from)} – ${formatDate(to)}`;
  if (from !== "") return `depuis le ${formatDate(from)}`;
  return to === "" ? "" : `jusqu’au ${formatDate(to)}`;
}

interface Props {
  filters: LineFilters;
  patch: (changes: Partial<LineFilters>) => void;
  searchLabel: string;
  currency: string;
  currencies: readonly string[];
  journals?: readonly Journal[];
  debtors?: boolean;
  letteringApart?: boolean;
  before?: ReactNode;
  after?: ReactNode;
}

export function LineFilterBar({ filters, patch, searchLabel, currency, currencies, journals = JOURNALS, debtors = false, letteringApart = false, before, after }: Props) {
  const period = periodText(filters.from, filters.to);
  const more = [!letteringApart && filters.lettering !== "all", filters.side !== "", filters.debtorsOnly, filters.currency !== ""].filter(Boolean).length;
  const amounts = [filters.amountMin, filters.amountMax].filter((value) => value !== "").length;
  const chosen = filters.journals.filter((journal) => journals.includes(journal));
  return (
    <>
      <ListSearch
        label={searchLabel}
        placeholder="Libellé, pièce, montant, tiers…"
        value={filters.q}
        onChange={(q) => { patch({ q }); }}
        fields={LINE_SEARCH_FIELDS}
        field={filters.searchIn}
        onFieldChange={(searchIn) => { patch({ searchIn: readLineFilters({ searchIn }).searchIn }); }}
      />
      {before}
      <FilterButton label="Période" icon={CalendarDays} {...(period === "" ? {} : { value: period, onClear: () => { patch({ from: "", to: "" }); } })}>
        <DateRangeField legend="Période" from={filters.from} to={filters.to} onFromChange={(from) => { patch({ from }); }} onToChange={(to) => { patch({ to }); }} {...(periodError(filters.from, filters.to) === undefined ? {} : { error: "La date de fin précède la date de début." })} />
      </FilterButton>
      {journals.length > 1 ? (
        <FilterButton label="Journal" icon={BookOpen} {...(chosen.length === 0 ? {} : { count: chosen.length, onClear: () => { patch({ journals: [] }); } })}>
          <FilterOptions label="Journal" options={journalOptions(journals)} selected={chosen} onChange={(next) => { patch({ journals: readLineFilters({ journals: next }).journals }); }} />
        </FilterButton>
      ) : null}
      {after}
      <FilterButton label="Montant" icon={Banknote} {...(amounts === 0 ? {} : { count: amounts, onClear: () => { patch({ amountMin: "", amountMax: "" }); } })}>
        <TextField label="Montant minimum" placeholder="0,00" inputMode="decimal" value={filters.amountMin} onChange={(event) => { patch({ amountMin: event.target.value }); }} />
        <TextField label="Montant maximum" placeholder="1 000,00" inputMode="decimal" value={filters.amountMax} onChange={(event) => { patch({ amountMax: event.target.value }); }} />
      </FilterButton>
      <FilterButton label="Plus de filtres" icon={SlidersHorizontal} {...(more === 0 ? {} : { count: more, onClear: () => { patch({ ...(letteringApart ? {} : { lettering: "all" }), side: "", debtorsOnly: false, currency: "" }); } })}>
        {letteringApart ? null : <FilterOptions label="Lettrage" options={[{ value: "open", label: "Non lettrées" }, { value: "matched", label: "Lettrées" }]} selected={filters.lettering === "all" ? [] : [filters.lettering]} onChange={(next) => { patch({ lettering: readLineFilters({ lettering: next.at(-1) ?? "all" }).lettering }); }} single />}
        <FilterOptions label="Sens" options={SIDES} selected={filters.side === "" ? [] : [filters.side]} onChange={(next) => { patch({ side: readLineFilters({ side: next.at(-1) ?? "" }).side }); }} single />
        {debtors ? (
          <FilterOptions label="Solde" options={[{ value: "1", label: "Tiers débiteurs seulement" }]} selected={filters.debtorsOnly ? ["1"] : []} onChange={(next) => { patch({ debtorsOnly: next.length > 0 }); }} />
        ) : null}
        <FilterOptions label="Devise" options={currencies.map((code) => ({ value: code, label: code }))} selected={[currency]} onChange={(next) => { patch({ currency: next.at(-1) ?? "" }); }} single />
      </FilterButton>
    </>
  );
}
