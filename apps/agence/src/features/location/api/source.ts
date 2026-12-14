import type { ApiClient, Query } from "@eguardimmo/api";
import { createTransport } from "@/features/portefeuille/api/apiTransport";
import { inspectionListSchema, leaseDetailSchema, leaseDocumentsSchema, leaseListSchema, noticeListSchema, sharedDocumentsSchema, unitContextSchema } from "./schemas";

export function createApiLocationSource({ client, organizationId }: { client: ApiClient; organizationId: string }) {
  const transport = createTransport(client, organizationId);
  const segment = encodeURIComponent;

  return {
    leases: (query: Query) => transport.get("/reporting/leases", leaseListSchema, query),
    lease: async (leaseId: string) => (await transport.get(`/reporting/leases/${segment(leaseId)}`, leaseDetailSchema)).data,
    notices: (query: Query) => transport.get("/reporting/notices", noticeListSchema, query),
    inspections: (query: Query) => transport.get("/reporting/inspections", inspectionListSchema, query),
    unitContext: async (unitId: string) => (await transport.get(`/reporting/portfolio/${segment(unitId)}`, unitContextSchema)).data,
    leaseDocuments: async (leaseId: string) => (await transport.get("/documents/library", leaseDocumentsSchema, { subject_type: "lease", subject_id: leaseId })).data,
    sharedDocuments: async (leaseId: string) => (await transport.get(`/leases/${segment(leaseId)}/documents`, sharedDocumentsSchema)).data,
  };
}

export type LocationSource = ReturnType<typeof createApiLocationSource>;
