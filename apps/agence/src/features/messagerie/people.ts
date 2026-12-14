"use client";

import { useOrganizationSession } from "@eguardimmo/shell";
import { useQuery } from "@tanstack/react-query";
import { createApiLocationSource } from "@/features/location/api/source";
import { createApiReportingSource } from "@/features/portefeuille/api/reportingSource";

const PAGE = 100;

export interface Person {
  id: string;
  name: string;
}

export interface TenantPerson extends Person {
  leases: { id: string; label: string }[];
}

async function everyPage<T>(read: (page: number) => Promise<{ data: T[]; meta: { last_page: number } }>): Promise<T[]> {
  const first = await read(1);
  const rows = [...first.data];
  for (let page = 2; page <= first.meta.last_page; page += 1) rows.push(...(await read(page)).data);
  return rows;
}

const byName = (left: Person, right: Person) => left.name.localeCompare(right.name, "fr");

export function useMandantPeople(enabled: boolean) {
  const session = useOrganizationSession();
  return useQuery({
    queryKey: ["messagerie-agence", "mandants", session?.organization.organization],
    enabled: enabled && session !== null,
    queryFn: async (): Promise<Person[]> => {
      if (session === null) throw new Error("Session absente");
      const source = createApiReportingSource({ client: session.client, organizationId: session.organization.organization });
      const rows = await everyPage((page) => source.mandants({ page, per_page: PAGE }));
      return rows.map((row) => ({ id: row.mandant.id, name: row.mandant.display_name })).sort(byName);
    },
    retry: false,
    staleTime: 60_000,
  });
}

export function useTenantPeople(enabled: boolean) {
  const session = useOrganizationSession();
  return useQuery({
    queryKey: ["messagerie-agence", "locataires", session?.organization.organization],
    enabled: enabled && session !== null,
    queryFn: async (): Promise<TenantPerson[]> => {
      if (session === null) throw new Error("Session absente");
      const source = createApiLocationSource({ client: session.client, organizationId: session.organization.organization });
      const rows = await everyPage((page) => source.leases({ view: "all", page, per_page: PAGE }));
      const people = new Map<string, TenantPerson>();
      for (const lease of rows) {
        const label = lease.unit === null ? `Bail ${lease.reference}` : `Bail ${lease.reference}, ${lease.unit.reference}`;
        for (const tenant of lease.tenants) {
          const person = people.get(tenant.id) ?? { id: tenant.id, name: tenant.display_name, leases: [] };
          person.leases.push({ id: lease.id, label });
          people.set(tenant.id, person);
        }
      }
      return [...people.values()].sort(byName);
    },
    retry: false,
    staleTime: 60_000,
  });
}

export function useMandantMandates(mandantId: string | null) {
  const session = useOrganizationSession();
  return useQuery({
    queryKey: ["messagerie-agence", "mandats", session?.organization.organization, mandantId],
    enabled: mandantId !== null && session !== null,
    queryFn: async () => {
      if (session === null || mandantId === null) throw new Error("Session absente");
      const source = createApiReportingSource({ client: session.client, organizationId: session.organization.organization });
      const rows = await everyPage((page) => source.mandates({ mandant: mandantId, page, per_page: PAGE }));
      return rows.map((row) => ({ id: row.id, label: `Mandat ${row.reference}` }));
    },
    retry: false,
    staleTime: 60_000,
  });
}
