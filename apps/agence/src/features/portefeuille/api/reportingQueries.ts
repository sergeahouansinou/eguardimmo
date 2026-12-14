"use client";

import type { Query } from "@eguardimmo/api";
import { useOrganizationSession } from "@eguardimmo/shell";
import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { useMemo } from "react";
import { portefeuilleKeys } from "../queries";
import { MandatesApiError, NO_ORGANIZATION_MESSAGE } from "./apiErrors";
import { createApiReportingSource } from "./reportingSource";
import type { ReportingSource } from "./reportingSource";

const WRITER_ROLES: readonly string[] = ["owner", "admin", "manager"];
const FINAL_KINDS: readonly string[] = ["unauthenticated", "forbidden", "agency_only", "not_found", "conflict", "not_clean", "invalid"];

const retry = (failureCount: number, error: unknown): boolean => !(error instanceof MandatesApiError && FINAL_KINDS.includes(error.kind)) && failureCount < 2;

export function useReporting() {
  const session = useOrganizationSession();
  const client = session?.client;
  const organizationId = session?.organization.organization ?? null;
  const source = useMemo(() => (client && organizationId ? createApiReportingSource({ client, organizationId }) : null), [client, organizationId]);

  return {
    source,
    client,
    organizationId,
    canWrite: WRITER_ROLES.includes(session?.organization.role ?? ""),
  };
}

function useReportingQuery<T>(key: readonly unknown[], run: (source: ReportingSource) => Promise<T>, enabled = true) {
  const { source, organizationId } = useReporting();
  return useQuery({
    queryKey: [...portefeuilleKeys.all, "reporting", organizationId, ...key],
    queryFn: () => {
      if (source === null) throw new MandatesApiError("no_organization", NO_ORGANIZATION_MESSAGE);
      return run(source);
    },
    enabled: enabled && source !== null,
    placeholderData: keepPreviousData,
    retry,
  });
}

export const useMandantList = (query: Query) => useReportingQuery(["mandants", query], (source) => source.mandants(query));
export const useMandantOverview = (partyId: string) => useReportingQuery(["mandant", partyId], (source) => source.mandant(partyId));
export const useMandateList = (query: Query, enabled = true) => useReportingQuery(["mandates", query], (source) => source.mandates(query), enabled);
export const useMandateOverview = (mandateId: string) => useReportingQuery(["mandate", mandateId], (source) => source.mandate(mandateId));
export const useTerminationPreview = (mandateId: string, query: Query, enabled: boolean) =>
  useReportingQuery(["termination", mandateId, query], (source) => source.terminationPreview(mandateId, query), enabled);
