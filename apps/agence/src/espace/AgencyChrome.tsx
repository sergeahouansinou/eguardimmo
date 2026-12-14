"use client";

import { SavedViewsProvider, ShellChromeProvider, useOrganizationSession } from "@eguardimmo/shell";
import type { SearchScope, ShellChrome } from "@eguardimmo/shell";
import type { ReactNode } from "react";
import { useModuleAccess } from "@/features/org/access";
import { useShellCounts } from "./useShellCounts";

export const AGENCY_SEARCH_PROMPT = "Rechercher un bien, un locataire, une dette, une écriture…";

export const AGENCY_SEARCH_SCOPES: readonly SearchScope[] = [
  { id: "biens", label: "Biens" },
  { id: "locataires", label: "Locataires" },
  { id: "dettes", label: "Dettes" },
  { id: "mandants", label: "Mandants" },
  { id: "ecritures", label: "Écritures" },
  { id: "documents", label: "Documents" },
  { id: "baux", label: "Baux" },
  { id: "contacts", label: "Contacts" },
];

export function AgencyChrome({ children }: { children: ReactNode }) {
  const session = useOrganizationSession();
  const access = useModuleAccess();
  const counts = useShellCounts(session ? { client: session.client, organization: session.organization.organization } : null);
  const chrome: ShellChrome = {
    brand: "eGuardImmo",
    spaceTag: "Agence",
    createLabel: "Nouveau",
    searchPrompt: AGENCY_SEARCH_PROMPT,
    ...(session ? { searchScopes: AGENCY_SEARCH_SCOPES.filter((scope) => scope.id !== "ecritures" || access.accounting) } : {}),
    counts,
  };
  const content = <ShellChromeProvider chrome={chrome}>{children}</ShellChromeProvider>;
  if (!session) return content;
  return (
    <SavedViewsProvider client={session.client} organizationId={session.organization.organization}>
      {content}
    </SavedViewsProvider>
  );
}
