"use client";

import { useOrganizationSession } from "@eguardimmo/shell";
import { useQuery } from "@tanstack/react-query";
import { z } from "zod";
import { createApiLocationSource } from "@/features/location/api/source";
import { createTransport } from "@/features/portefeuille/api/apiTransport";

export const openInterventionSchema = z.object({
  data: z.array(z.object({ id: z.string(), title: z.string(), priority: z.enum(["urgent", "normal", "low"]) })),
});

export function useThreadLease(leaseId: string | null) {
  const session = useOrganizationSession();
  return useQuery({
    queryKey: ["messagerie-agence", "bail", session?.organization.organization, leaseId],
    enabled: leaseId !== null && session !== null,
    queryFn: () => {
      if (session === null || leaseId === null) throw new Error("Session absente");
      return createApiLocationSource({ client: session.client, organizationId: session.organization.organization }).lease(leaseId);
    },
    retry: false,
    staleTime: 60_000,
  });
}

export function useThreadIntervention(leaseId: string | null, unitId: string | null) {
  const session = useOrganizationSession();
  return useQuery({
    queryKey: ["messagerie-agence", "intervention", session?.organization.organization, leaseId, unitId],
    enabled: leaseId !== null && unitId !== null && session !== null,
    queryFn: async () => {
      if (session === null || leaseId === null || unitId === null) throw new Error("Session absente");
      const transport = createTransport(session.client, session.organization.organization);
      const read = (scope: { lease_id: string } | { unit_id: string }) =>
        transport.get("/interventions", openInterventionSchema, { ...scope, tab: "open", sort: "priority", per_page: 1 });
      // Une intervention saisie par l'équipe ne porte pas de bail : elle ne se retrouve que par le lot.
      const byLease = (await read({ lease_id: leaseId })).data[0];
      return byLease ?? (await read({ unit_id: unitId })).data[0] ?? null;
    },
    retry: false,
    staleTime: 60_000,
  });
}
