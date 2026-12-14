"use client";

import type { ApiClient } from "@eguardimmo/api";
import { useOrganizationSession } from "@eguardimmo/shell";
import { useQuery } from "@tanstack/react-query";
import { useState } from "react";
import type { z } from "zod";
import { OrgApiError } from "@/features/org/errors";
import { createOrgTransport } from "@/features/org/transport";
import { collectionsSchema, invoiceOverviewSchema, onlineOverviewSchema, previewSchema, rentOverviewSchema } from "./schemas";

export type OverviewQuery = Readonly<Record<string, string | number | readonly string[] | undefined>>;

const FINAL_KINDS: readonly string[] = ["unauthenticated", "forbidden", "two_factor_required", "not_found", "invalid", "rate_limited", "no_organization"];

export interface Endpoint<S extends z.ZodType> {
  path: string;
  schema: S;
  root: readonly string[];
}

const endpoint = <S extends z.ZodType>(path: string, schema: S, ...root: string[]): Endpoint<S> => ({ path, schema, root });

// Les clés vivent sous les racines des actions existantes : une écriture rafraîchit la liste.
export const ENDPOINTS = {
  rent: endpoint("/rent/overview", rentOverviewSchema, "gestion", "rent", "overview"),
  invoices: endpoint("/invoices/overview", invoiceOverviewSchema, "gestion", "invoicing", "overview"),
  collections: endpoint("/reporting/collections", collectionsSchema, "gestion", "rent", "collections"),
  preview: endpoint("/reporting/collections/preview", previewSchema, "gestion", "rent", "collection-preview"),
  online: endpoint("/online-payments/overview", onlineOverviewSchema, "gestion", "tenant-requests", "online-overview"),
};

// Le client partagé n'émet qu'une valeur par clé : les listes `method[]` sont ajoutées à l'adresse.
function splitQuery(path: string, query: OverviewQuery): { path: string; scalar: Record<string, string | number | undefined> } {
  const scalar: Record<string, string | number | undefined> = {};
  const pairs: string[] = [];
  for (const [key, value] of Object.entries(query)) {
    if (typeof value === "object") pairs.push(...value.map((item) => `${encodeURIComponent(`${key}[]`)}=${encodeURIComponent(item)}`));
    else scalar[key] = value;
  }
  return { path: pairs.length === 0 ? path : `${path}?${pairs.join("&")}`, scalar };
}

export function fetchOverview<S extends z.ZodType>(client: ApiClient, organizationId: string, target: Endpoint<S>, query: OverviewQuery): Promise<z.output<S>> {
  const { path, scalar } = splitQuery(target.path, query);
  return createOrgTransport(client, organizationId).get(path, target.schema, scalar);
}

export function useFinanceSession() {
  const session = useOrganizationSession();
  return { client: session?.client, organizationId: session?.organization.organization ?? null, role: session?.organization.role ?? null };
}

export interface Overview<T> {
  data: T | undefined;
  stale: boolean;
  error: unknown;
  fetching: boolean;
  retry: () => void;
}

export function useOverview<S extends z.ZodType>(target: Endpoint<S>, query: OverviewQuery, enabled = true): Overview<z.output<S>> {
  const { client, organizationId } = useFinanceSession();
  const result = useQuery({
    queryKey: [...target.root, organizationId, query],
    queryFn: () => {
      if (!client || organizationId === null) throw new OrgApiError("no_organization", "Aucune organisation n’est sélectionnée.");
      return fetchOverview(client, organizationId, target, query);
    },
    enabled: enabled && Boolean(client) && organizationId !== null,
    retry: (failures, error) => !(error instanceof OrgApiError && FINAL_KINDS.includes(error.kind)) && failures < 1,
  });
  const [kept, setKept] = useState<{ value: z.output<S> } | null>(null);
  const fresh = result.data;
  if (fresh !== undefined && fresh !== kept?.value) setKept({ value: fresh });

  return {
    data: enabled ? (fresh ?? kept?.value) : undefined,
    stale: enabled && fresh === undefined && kept !== null,
    error: result.isError ? result.error : null,
    fetching: result.isFetching,
    retry: () => { void result.refetch(); },
  };
}
