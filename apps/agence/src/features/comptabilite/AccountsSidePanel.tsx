"use client";

import { TextField } from "@eguardimmo/ui";
import { useState } from "react";
import { LinkButton } from "@/features/kit";
import { matchesQuery } from "@/lib/text";
import type { PartiesPage } from "./api/schemas";
import { balanceText } from "./ledgerView";
import { comptabilitePaths } from "./paths";
import type { Account } from "./schemas";

interface Props {
  accounts: readonly Account[];
  currency: string;
  selected: string;
  party: string;
  parties: PartiesPage | undefined;
  partiesError: boolean;
  onAccount: (id: string) => void;
  onParty: (id: string) => void;
}

const ROW = "flex min-h-9 w-full min-w-0 cursor-pointer items-center justify-between gap-2 rounded-md px-2 text-left text-body hover:bg-muted focus-visible:outline-2 focus-visible:outline-focus";

export function AccountsSidePanel({ accounts, currency, selected, party, parties, partiesError, onAccount, onParty }: Props) {
  const [query, setQuery] = useState("");
  const balanceOf = (account: Account) => account.balances.find((balance) => balance.currency === currency);
  const shown = accounts.filter((account) => matchesQuery(query, account.code, account.label)).sort((a, b) => a.code.localeCompare(b.code, "fr", { numeric: true }));
  return (
    <section aria-label="Comptes" className="flex min-w-0 flex-col gap-2 self-start rounded-lg border border-line bg-surface p-3">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <h2 className="text-body-strong font-semibold text-fg">Comptes</h2>
        <LinkButton href={comptabilitePaths.accounts} size="sm">
          Plan comptable
        </LinkButton>
      </div>
      <TextField label="Filtrer les comptes" placeholder="Filtrer les comptes" value={query} onChange={(event) => { setQuery(event.target.value); }} />
      <ul className="flex max-h-[28rem] flex-col overflow-y-auto">
        {shown.map((account) => {
          const balance = balanceOf(account);
          const active = account.id === selected;
          return (
            <li key={account.id}>
              <button type="button" aria-pressed={active} onClick={() => { onAccount(active ? "all" : account.id); }} className={`${ROW} ${active ? "bg-action-subtle font-semibold text-action-on-subtle" : "text-fg"}`}>
                <span className="min-w-0 truncate">
                  {account.code} {account.label}
                </span>
                <span className="shrink-0 text-caption tabular-nums">{balance === undefined ? "" : balanceText(balance, account.normalSide)}</span>
              </button>
              {active ? (
                <ul aria-label={`Sous-comptes de ${account.label}`} className="flex flex-col pl-4">
                  {partiesError ? <li className="px-2 py-1 text-caption text-fg-danger">Sous-comptes non vérifiables pour le moment.</li> : null}
                  {parties?.items.map((item) => (
                    <li key={item.party.id}>
                      <button type="button" aria-pressed={item.party.id === party} onClick={() => { onParty(item.party.id === party ? "" : item.party.id); }} className={`${ROW} ${item.party.id === party ? "bg-action-subtle text-action-on-subtle" : "text-fg-muted"}`}>
                        <span className="min-w-0 truncate">{item.party.name ?? "Tiers sans nom"}</span>
                        <span className="shrink-0 text-caption tabular-nums">{balanceText(item.balance, account.normalSide)}</span>
                      </button>
                    </li>
                  ))}
                  {parties !== undefined && parties.total > parties.items.length ? (
                    <li className="px-2 py-1 text-caption text-fg-subtle">{`${String(parties.total - parties.items.length)} autres sous-comptes : utilisez la recherche.`}</li>
                  ) : null}
                </ul>
              ) : null}
            </li>
          );
        })}
      </ul>
    </section>
  );
}
