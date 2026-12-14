"use client";

import { useOrganizationSession } from "@eguardimmo/shell";
import type { DataSearch } from "@eguardimmo/shell";
import { useMemo } from "react";
import { useModuleAccess } from "@/features/org/access";
import { dataSource } from "@/lib/env";
import { createAgencySearch } from "./agencySearch";
import { agencyQuickActions } from "./quickActions";

export function useAgencySearch(): DataSearch | undefined {
  const session = useOrganizationSession();
  const access = useModuleAccess();
  const client = session?.client ?? null;
  const organizationId = session?.organization.organization ?? null;
  return useMemo(
    () => (dataSource === "api" && client !== null && organizationId !== null
      ? Object.assign(createAgencySearch(client, organizationId, Date.now, { accounting: access.accounting, photoUrl: (path) => client.url(path) }), { quickActions: agencyQuickActions({ accounting: access.accounting }) })
      : undefined),
    [client, organizationId, access.accounting],
  );
}
