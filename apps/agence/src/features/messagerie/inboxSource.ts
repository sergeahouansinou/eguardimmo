"use client";

import { POLL, pollEvery, staffKeys, staffThreadPayload, toStaffSummary } from "@eguardimmo/messagerie";
import type { StaffThreadSummary } from "@eguardimmo/messagerie";
import { useOrganizationSession } from "@eguardimmo/shell";
import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { z } from "zod";
import { createTransport } from "@/features/portefeuille/api/apiTransport";

const count = z.number().int().nonnegative();

export const partyTypeSchema = z.enum(["individual", "civil_company", "joint_ownership", "company"]);

export const unifiedInboxSchema = z.object({
  data: z.array(staffThreadPayload.extend({ party_type: partyTypeSchema.nullable() })),
  meta: z.object({
    page: count,
    per_page: count,
    total: count,
    last_page: count,
    tabs: z.object({ all: count, unread: count, owner: count, tenant: count }),
    kpis: z.object({
      unread: z.object({ total: count, tenant: count, owner: count }),
      stale: z.object({
        count,
        oldest: z
          .object({ conversation_id: z.string(), party_name: z.string().nullable(), lease: z.object({ id: z.string(), reference: z.string().nullable() }).nullable() })
          .nullable(),
      }),
      response_time: z.object({ average_minutes: count.nullable(), replies_count: count, window_days: count }),
    }),
  }),
});

export type InboxTab = "all" | "unread" | "owner" | "tenant";
export type PartyType = z.infer<typeof partyTypeSchema>;
export type InboxThread = StaffThreadSummary & { partyType: PartyType | null };
export type InboxKpis = z.infer<typeof unifiedInboxSchema>["meta"]["kpis"];

export interface InboxQuery {
  tab: InboxTab;
  q: string;
  mandant: string | null;
  page: number;
  perPage: number;
}

export function useUnifiedInbox(query: InboxQuery) {
  const session = useOrganizationSession();
  return useQuery({
    queryKey: [...staffKeys.lists, "unified", session?.organization.organization, query],
    enabled: session !== null,
    queryFn: async () => {
      if (session === null) throw new Error("Session absente");
      const transport = createTransport(session.client, session.organization.organization);
      const payload = await transport.get("/conversations/external", unifiedInboxSchema, {
        ...(query.tab === "all" ? {} : { tab: query.tab }),
        ...(query.q === "" ? {} : { q: query.q }),
        ...(query.mandant === null ? {} : { mandant: query.mandant }),
        page: query.page,
        per_page: query.perPage,
      });
      return {
        threads: payload.data.map((row): InboxThread => ({ ...toStaffSummary(row), partyType: row.party_type })),
        meta: payload.meta,
      };
    },
    placeholderData: keepPreviousData,
    refetchInterval: pollEvery(POLL.inbox),
    retry: false,
    staleTime: 0,
  });
}
