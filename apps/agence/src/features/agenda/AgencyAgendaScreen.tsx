"use client";

import { AgencyAgendaPage, tenantRequestsPaths } from "@eguardimmo/gestion";
import type { AgendaExtraFlowProps } from "@eguardimmo/gestion";
import { useEffect } from "react";
import { MandatesApiError } from "@/features/portefeuille/api/apiErrors";
import { useInspectionList } from "@/features/location/api/queries";

const PAGE_SIZE = 100;

const KIND_TITLES = { entry: "État des lieux d’entrée", exit: "État des lieux de sortie" } as const;

function previousDay(iso: string): string {
  const date = new Date(`${iso}T12:00:00Z`);
  date.setUTCDate(date.getUTCDate() - 1);
  return date.toISOString().slice(0, 10);
}

function InspectionsFlow({ range, propertyId, unitId, q, report }: AgendaExtraFlowProps) {
  const query = useInspectionList({
    date_from: range.from,
    date_to: previousDay(range.to),
    per_page: PAGE_SIZE,
    ...(propertyId ? { property: propertyId } : {}),
    ...(q ? { q } : {}),
  });
  const { data, error, isError } = query;

  useEffect(() => {
    if (isError) {
      report({ items: [], status: error instanceof MandatesApiError && error.kind === "forbidden" ? "forbidden" : "error", truncated: false });
      return;
    }
    if (data === undefined) return;
    const rows = data.data.filter((row) => unitId === "" || row.unit?.id === unitId);
    report({
      status: "ready",
      truncated: data.meta.total > data.data.length,
      items: rows.map((row) => ({
        key: `inspection:${row.id}`,
        source: "inspection",
        date: row.performed_on,
        time: null,
        title: KIND_TITLES[row.kind],
        label: "État des lieux",
        href: tenantRequestsPaths.inspection(row.id),
        alert: false,
        detail: [row.unit?.reference, ...row.tenants.map((tenant) => tenant.display_name)].filter(Boolean).join(", ") || undefined,
      })),
    });
  }, [data, error, isError, unitId, report]);

  return null;
}

export function AgencyAgendaScreen() {
  return <AgencyAgendaPage InspectionsFlow={InspectionsFlow} />;
}
