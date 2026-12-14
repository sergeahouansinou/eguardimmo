"use client";

import { CampaignDetailPage } from "@eguardimmo/messagerie";
import { AgencyCampaignEditor } from "./CampaignEditor";
import { AgencyCampaignsPage } from "./CampaignsPage";

export function ApiCampaignsList() {
  return <AgencyCampaignsPage />;
}

export function ApiCampaignEditor({ id }: { id?: string }) {
  return <AgencyCampaignEditor campaignId={id ?? null} />;
}

export function ApiCampaignDetail({ id }: { id: string }) {
  return <CampaignDetailPage campaignId={id} />;
}
