import { toApiError } from "@eguardimmo/api";
import type { ApiClient, Query } from "@eguardimmo/api";
import { translateApiError, unexpectedResponse } from "./apiErrors";
import { createTransport } from "./apiTransport";
import { mandantListSchema, mandantOverviewSchema, mandateListSchema, mandateOverviewSchema, terminationPreviewSchema } from "./reportingSchemas";
import type { MandantList, MandantOverview, MandateList, MandateOverview, ReportingDocument, TerminationPreview } from "./reportingSchemas";

export interface ReportingSource {
  mandants: (query: Query) => Promise<MandantList>;
  mandant: (partyId: string) => Promise<MandantOverview>;
  mandates: (query: Query) => Promise<MandateList>;
  mandate: (mandateId: string) => Promise<MandateOverview>;
  terminationPreview: (mandateId: string, query: Query) => Promise<TerminationPreview>;
  documentFile: (document: ReportingDocument) => Promise<Blob>;
}

export function documentPath(organizationId: string, document: ReportingDocument): string | null {
  const base = `/api/v1/org/${encodeURIComponent(organizationId)}`;
  if (document.file_id !== null) return `${base}/documents/files/${encodeURIComponent(document.file_id)}/download`;
  return document.report_id === null ? null : `${base}/reporting/management-reports/${encodeURIComponent(document.report_id)}/pdf`;
}

export function createApiReportingSource({ client, organizationId }: { client: ApiClient; organizationId: string }): ReportingSource {
  const transport = createTransport(client, organizationId);
  const segment = encodeURIComponent;

  return {
    mandants: (query) => transport.get("/reporting/mandants", mandantListSchema, query),
    mandant: async (partyId) => (await transport.get(`/reporting/mandants/${segment(partyId)}`, mandantOverviewSchema)).data,
    mandates: (query) => transport.get("/reporting/mandates", mandateListSchema, query),
    mandate: async (mandateId) => (await transport.get(`/reporting/mandates/${segment(mandateId)}`, mandateOverviewSchema)).data,
    terminationPreview: async (mandateId, query) => (await transport.get(`/reporting/mandates/${segment(mandateId)}/termination-preview`, terminationPreviewSchema, query)).data,
    documentFile: async (document) => {
      const path = documentPath(organizationId, document);
      if (path === null) throw unexpectedResponse("file_id");
      const response = await fetch(client.url(path), { credentials: "include", headers: { "X-Requested-With": "XMLHttpRequest" } });
      if (!response.ok) throw translateApiError(await toApiError(response));
      return response.blob();
    },
  };
}
