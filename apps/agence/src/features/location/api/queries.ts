"use client";

import type { Query } from "@eguardimmo/api";
import { useOrganizationSession } from "@eguardimmo/shell";
import { keepPreviousData, useQuery, useQueryClient } from "@tanstack/react-query";
import { useCallback, useMemo } from "react";
import { MandatesApiError, NO_ORGANIZATION_MESSAGE } from "@/features/portefeuille/api/apiErrors";
import { createApiLocationSource } from "./source";
import type { LocationSource } from "./source";

export const locationKeys = { all: ["agence", "location"] as const };

const WRITER_ROLES: readonly string[] = ["owner", "admin", "manager"];
const FINAL_KINDS: readonly string[] = ["unauthenticated", "forbidden", "agency_only", "not_found", "conflict", "invalid"];

const retry = (failureCount: number, error: unknown): boolean => !(error instanceof MandatesApiError && FINAL_KINDS.includes(error.kind)) && failureCount < 2;

export function useLocation() {
  const session = useOrganizationSession();
  const client = session?.client;
  const organizationId = session?.organization.organization ?? null;
  const source = useMemo(() => (client && organizationId ? createApiLocationSource({ client, organizationId }) : null), [client, organizationId]);
  const canWrite = WRITER_ROLES.includes(session?.organization.role ?? "");

  return { source, organizationId, canWrite, canRecordPayment: canWrite || session?.organization.role === "accountant" };
}

export function useRefreshLocation() {
  const queryClient = useQueryClient();
  return useCallback(() => queryClient.invalidateQueries({ queryKey: locationKeys.all }), [queryClient]);
}

function useLocationQuery<T>(key: readonly unknown[], run: (source: LocationSource) => Promise<T>, enabled = true) {
  const { source, organizationId } = useLocation();
  return useQuery({
    queryKey: [...locationKeys.all, organizationId, ...key],
    queryFn: () => {
      if (source === null) throw new MandatesApiError("no_organization", NO_ORGANIZATION_MESSAGE);
      return run(source);
    },
    enabled: enabled && source !== null,
    placeholderData: keepPreviousData,
    retry,
  });
}

export const useLeaseList = (query: Query, enabled = true) => useLocationQuery(["leases", query], (source) => source.leases(query), enabled);
export const useLeaseDetail = (leaseId: string) => useLocationQuery(["lease", leaseId], (source) => source.lease(leaseId));
export const useNoticeList = (query: Query, enabled = true) => useLocationQuery(["notices", query], (source) => source.notices(query), enabled);
export const useInspectionList = (query: Query, enabled = true) => useLocationQuery(["inspections", query], (source) => source.inspections(query), enabled);
export const useUnitContext = (unitId: string) => useLocationQuery(["unit", unitId], (source) => source.unitContext(unitId), unitId !== "");
export const useLeaseDocuments = (leaseId: string) => useLocationQuery(["documents", leaseId], (source) => source.leaseDocuments(leaseId));
export const useSharedDocuments = (leaseId: string, enabled: boolean) => useLocationQuery(["shared", leaseId], (source) => source.sharedDocuments(leaseId), enabled);
