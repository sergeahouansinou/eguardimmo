"use client";

import { FilterButton, FilterOptions, FilterTokens, ListSearch, TextField } from "@eguardimmo/ui";
import type { FilterToken } from "@eguardimmo/ui";
import { Banknote, BadgeCheck, House, MapPin } from "lucide-react";
import { useState } from "react";
import { formatMoney } from "@/features/org/format";
import { amountExample, formatAmountInput, parseAmount } from "@/lib/currency";
import type { Currency } from "@/lib/currency";
import { KIND_LABELS, STATUS_LABELS } from "./labels";
import { OVERVIEW_VIEWS } from "./overview";
import type { OverviewCriteria } from "./overview";
import { KINDS, STATUSES } from "./schemas";

export interface AnnoncesFiltersProps {
  criteria: OverviewCriteria;
  cities: readonly { id: string; label: string }[];
  currency: Currency | undefined;
  onChange: (patch: Partial<OverviewCriteria>) => void;
}

function RentBound({ label, value, currency, onChange }: { label: string; value: number | null; currency: Currency; onChange: (minor: number | null) => void }) {
  const [text, setText] = useState(value === null ? "" : formatAmountInput(value, currency));
  const invalid = text.trim() !== "" && parseAmount(text, currency) === null;
  return (
    <TextField
      label={label}
      inputMode="decimal"
      placeholder={`Ex. : ${amountExample(currency)}`}
      value={text}
      onChange={(event) => {
        const next = event.target.value;
        setText(next);
        if (next.trim() === "") onChange(null);
        else if (parseAmount(next, currency) !== null) onChange(parseAmount(next, currency));
      }}
      {...(invalid ? { error: "Montant invalide." } : {})}
    />
  );
}

const rentText = (amount: number, currency: Currency | undefined): string => (currency === undefined ? "défini" : formatMoney({ amount, currency }));

export function AnnoncesFilters({ criteria, cities, currency, onChange }: AnnoncesFiltersProps) {
  const cityOptions = cities.map((city) => ({ value: city.id, label: city.label }));
  return (
    <>
      <ListSearch label="Rechercher une annonce" placeholder="Titre, bien, ville…" value={criteria.search} onChange={(search) => { onChange({ search }); }} />
      <FilterButton label="Statut" icon={BadgeCheck} value={criteria.view === "all" ? undefined : STATUS_LABELS[criteria.view]} onClear={() => { onChange({ view: "all" }); }}>
        <FilterOptions
          single
          label="Statut"
          options={STATUSES.map((status) => ({ value: status, label: STATUS_LABELS[status] }))}
          selected={criteria.view === "all" ? [] : [criteria.view]}
          onChange={(selected) => { onChange({ view: OVERVIEW_VIEWS.find((view) => view === selected[0]) ?? "all" }); }}
        />
      </FilterButton>
      <FilterButton label="Type de location" icon={House} value={criteria.kind ? KIND_LABELS[criteria.kind] : undefined} onClear={() => { onChange({ kind: null }); }}>
        <FilterOptions
          single
          label="Type de location"
          options={KINDS.map((kind) => ({ value: kind, label: KIND_LABELS[kind] }))}
          selected={criteria.kind ? [criteria.kind] : []}
          onChange={(selected) => { onChange({ kind: KINDS.find((kind) => kind === selected[0]) ?? null }); }}
        />
      </FilterButton>
      <FilterButton label="Ville ou quartier" icon={MapPin} value={cityOptions.find((option) => option.value === criteria.city)?.label} onClear={() => { onChange({ city: null }); }}>
        {cityOptions.length > 0 ? (
          <FilterOptions single label="Ville" options={cityOptions} selected={criteria.city ? [criteria.city] : []} onChange={([city]) => { onChange({ city: city ?? null }); }} />
        ) : (
          <p className="text-caption text-fg-subtle">Aucune ville à proposer.</p>
        )}
      </FilterButton>
      <FilterButton label="Loyer" icon={Banknote} count={[criteria.priceMin, criteria.priceMax].filter((bound) => bound !== null).length} onClear={() => { onChange({ priceMin: null, priceMax: null }); }}>
        {currency ? (
          <div className="flex flex-col gap-2">
            <RentBound label="Loyer minimum" value={criteria.priceMin} currency={currency} onChange={(priceMin) => { onChange({ priceMin }); }} />
            <RentBound label="Loyer maximum" value={criteria.priceMax} currency={currency} onChange={(priceMax) => { onChange({ priceMax }); }} />
          </div>
        ) : (
          <p className="text-caption text-fg-subtle">Aucun loyer à filtrer.</p>
        )}
      </FilterButton>
    </>
  );
}

export function AnnoncesTokens({ criteria, cities, currency, onChange, onClearAll }: AnnoncesFiltersProps & { onClearAll: () => void }) {
  const tokens: FilterToken[] = [];
  const add = (id: string, label: string, value: string, patch: Partial<OverviewCriteria>) => {
    tokens.push({ id, label, value, onRemove: () => { onChange(patch); } });
  };
  if (criteria.kind) add("kind", "Type de location", KIND_LABELS[criteria.kind], { kind: null });
  if (criteria.city) add("city", "Ville", cities.find((city) => city.id === criteria.city)?.label ?? "Ville", { city: null });
  if (criteria.priceMin !== null) add("priceMin", "Loyer à partir de", rentText(criteria.priceMin, currency), { priceMin: null });
  if (criteria.priceMax !== null) add("priceMax", "Loyer jusqu’à", rentText(criteria.priceMax, currency), { priceMax: null });
  return <FilterTokens tokens={tokens} onClearAll={onClearAll} />;
}
