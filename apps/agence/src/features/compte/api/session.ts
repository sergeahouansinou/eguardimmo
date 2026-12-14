"use client";

import { useOrganizationSession } from "@eguardimmo/shell";
import { useQuery } from "@tanstack/react-query";
import { fetchTeam } from "./profileApi";

export function useAccountSession() {
  const session = useOrganizationSession();
  if (session === null) throw new Error("OrganizationGate manquant autour des écrans du compte.");
  return { client: session.client, organizationId: session.organization.organization, role: session.organization.role };
}

export const teamKey = (organizationId: string) => ["agence", "compte", "membres", organizationId] as const;

export function useOrgMembers() {
  const { client, organizationId } = useAccountSession();
  return useQuery({ queryKey: teamKey(organizationId), queryFn: () => fetchTeam(client, organizationId) });
}

const day = new Intl.DateTimeFormat("fr-FR", { day: "2-digit", month: "2-digit", year: "numeric", timeZone: "Europe/Paris" });
const moment = new Intl.DateTimeFormat("fr-FR", { dateStyle: "short", timeStyle: "short", timeZone: "Europe/Paris" });

export const formatDay = (value: string) => day.format(new Date(value));
export const formatMoment = (value: string) => moment.format(new Date(value));
