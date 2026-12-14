"use client";

import { SENDING_POLL_MS, campaignKeys, campaignListPayload, pollEvery, toCampaign } from "@eguardimmo/messagerie";
import type { ApiCampaign } from "@eguardimmo/messagerie";
import { useOrganizationSession } from "@eguardimmo/shell";
import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { z } from "zod";
import { createTransport } from "@/features/portefeuille/api/apiTransport";
import type { CampaignFilters } from "./listFilters";

const count = z.number().int().nonnegative();

export const agencyCampaignListSchema = campaignListPayload.extend({
  data: z.array(
    campaignListPayload.shape.data.element.extend({
      building_names: z.array(z.string()),
      estimated_recipient_count: count.nullable(),
    }),
  ),
  meta: z.object({ page: count, last_page: count, per_page: count, total: count }),
  stats: campaignListPayload.shape.stats.extend({ skipped_no_email: count }),
});

export type CampaignLine = ApiCampaign & { buildingNames: string[]; estimatedRecipientCount: number | null };

const poll = pollEvery(SENDING_POLL_MS);

export function useCampaignList(filters: CampaignFilters, search: string, page: number) {
  const session = useOrganizationSession();
  const query = {
    ...(filters.status === "" ? {} : { status: filters.status }),
    ...(search === "" ? {} : { search, search_in: filters.searchIn }),
    ...(filters.building === "" ? {} : { building: filters.building }),
    ...(filters.period === "" ? {} : { period: filters.period }),
    ...(filters.audience === "" ? {} : { audience: filters.audience }),
    ...(filters.sort === "" ? {} : { sort: filters.sort, direction: filters.direction }),
    page,
    per_page: filters.perPage,
  };
  return useQuery({
    queryKey: [...campaignKeys.lists, "agence", session?.organization.organization, query],
    enabled: session !== null,
    queryFn: async () => {
      if (session === null) throw new Error("Session absente");
      const transport = createTransport(session.client, session.organization.organization);
      const payload = await transport.get("/campaigns", agencyCampaignListSchema, query);
      return {
        rows: payload.data.map(
          (row): CampaignLine => ({ ...toCampaign(row), buildingNames: row.building_names, estimatedRecipientCount: row.estimated_recipient_count }),
        ),
        counts: payload.counts,
        stats: payload.stats,
        meta: payload.meta,
      };
    },
    placeholderData: keepPreviousData,
    refetchInterval: (state) => (state.state.data?.rows.some((row) => row.status === "sending") ? poll(state) : false),
    retry: false,
    staleTime: 0,
  });
}
