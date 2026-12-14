"use client";

import { FilterButton, FilterOptions } from "@eguardimmo/ui";
import { ListChecks, Users, Wallet } from "lucide-react";
import { readLineFilters } from "./lineFilters";
import type { LineFilters } from "./lineFilters";
import type { PartiesPage } from "./api/schemas";
import type { Account } from "./schemas";

export function AccountFilter({ accounts, selected, onSelect }: { accounts: readonly Account[]; selected: string; onSelect: (id: string) => void }) {
  const account = accounts.find((candidate) => candidate.id === selected);
  return (
    <FilterButton label="Compte" icon={Wallet} {...(account === undefined ? {} : { value: account.code, onClear: () => { onSelect(""); } })}>
      <FilterOptions label="Compte" options={accounts.map((item) => ({ value: item.id, label: `${item.code} · ${item.label}` }))} selected={account === undefined ? [] : [selected]} onChange={(next) => { onSelect(next.at(-1) ?? ""); }} single />
    </FilterButton>
  );
}

export function PartyFilter({ account, parties, selected, onSelect }: { account: string; parties: PartiesPage | undefined; selected: string; onSelect: (id: string) => void }) {
  const items = parties?.items ?? [];
  const name = items.find((item) => item.party.id === selected)?.party.name ?? "Tiers choisi";
  return (
    <FilterButton label="Tiers" icon={Users} {...(selected === "" ? {} : { value: name, onClear: () => { onSelect(""); } })}>
      {account === "" ? (
        <p className="text-caption text-fg-subtle">Choisissez d’abord un compte.</p>
      ) : (
        <FilterOptions label="Tiers" options={items.map((item) => ({ value: item.party.id, label: item.party.name ?? "Tiers sans nom" }))} selected={selected === "" ? [] : [selected]} onChange={(next) => { onSelect(next.at(-1) ?? ""); }} single />
      )}
    </FilterButton>
  );
}

export function LetteringFilter({ value, onChange }: { value: LineFilters["lettering"]; onChange: (value: LineFilters["lettering"]) => void }) {
  return (
    <FilterButton label="Lettrage" icon={ListChecks} {...(value === "all" ? {} : { value: value === "open" ? "Non lettrées" : "Lettrées", onClear: () => { onChange("all"); } })}>
      <FilterOptions label="Lettrage" options={[{ value: "open", label: "Non lettrées" }, { value: "matched", label: "Lettrées" }]} selected={value === "all" ? [] : [value]} onChange={(next) => { onChange(readLineFilters({ lettering: next.at(-1) ?? "all" }).lettering); }} single />
    </FilterButton>
  );
}
