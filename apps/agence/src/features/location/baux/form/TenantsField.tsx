"use client";

import { locatairesPaths, tenantNameOf, useTenants } from "@eguardimmo/gestion";
import { Button, Combobox, Icon } from "@eguardimmo/ui";
import { X } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { fold } from "@/lib/text";

type Tenants = NonNullable<ReturnType<typeof useTenants>["data"]>;

export function TenantsField({ tenants, selected, onToggle, error }: { tenants: Tenants; selected: readonly string[]; onToggle: (tenantId: string) => void; error: string | undefined }) {
  const [query, setQuery] = useState("");
  const nameOf = (tenantId: string) => {
    const tenant = tenants.find((entry) => entry.id === tenantId);
    return tenant ? tenantNameOf(tenant) : tenantId;
  };
  const options = tenants
    .filter((tenant) => !selected.includes(tenant.id) && fold(tenantNameOf(tenant)).includes(fold(query.trim())))
    .map((tenant) => ({ value: tenant.id, label: `${tenantNameOf(tenant)}${tenant.status === "invite" ? " (invité)" : ""}` }));

  return (
    <div role="group" aria-label="Locataires du bail" className="flex min-w-0 flex-col gap-2">
      {selected.length > 0 ? (
        <ul aria-label="Locataires choisis" className="flex flex-wrap gap-1.5">
          {selected.map((tenantId) => (
            <li key={tenantId}>
              <Button type="button" variant="secondary" size="sm" aria-label={`Retirer ${nameOf(tenantId)}`} title={`Retirer ${nameOf(tenantId)}`} onClick={() => { onToggle(tenantId); }}>
                {nameOf(tenantId)}
                <Icon icon={X} />
              </Button>
            </li>
          ))}
        </ul>
      ) : null}
      <Combobox
        label="Locataire *"
        placeholder="Nom du locataire"
        value={query}
        onValueChange={setQuery}
        options={options}
        onSelect={(option) => {
          onToggle(option.value);
          setQuery("");
        }}
        minChars={0}
        emptyLabel={tenants.length === 0 ? "Aucun locataire disponible." : "Aucun locataire ne correspond à cette recherche."}
      />
      <p className="text-caption text-fg-subtle">Recherchez un locataire existant ou invitez-en un nouveau.</p>
      {error ? <span role="alert" className="text-caption text-fg-danger">{error}</span> : null}
      <div>
        <Button asChild variant="ghost" size="sm">
          <Link href={locatairesPaths.create}>Nouveau locataire</Link>
        </Button>
      </div>
    </div>
  );
}
