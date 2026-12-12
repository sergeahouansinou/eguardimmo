"use client";

import { useOrganizationSession } from "@eguardimmo/shell";
import type { DataSearch } from "@eguardimmo/shell";
import { useMemo } from "react";
import { dataSource } from "@/lib/env";
import { createAgencySearch } from "./agencySearch";

export function useAgencySearch(): DataSearch | undefined {
  const session = useOrganizationSession();
  const client = session?.client ?? null;
  const organizationId = session?.organization.organization ?? null;
  return useMemo(
    () => (dataSource === "api" && client !== null && organizationId !== null ? createAgencySearch(client, organizationId) : undefined),
    [client, organizationId],
  );
}
