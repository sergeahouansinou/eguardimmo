import type { SavedViewFilters } from "@eguardimmo/shell";
import { z } from "zod";

export const SEARCH_FIELDS = [
  { value: "all", label: "Tout" },
  { value: "subject", label: "Objet" },
  { value: "body", label: "Contenu" },
];

const filtersSchema = z.object({
  status: z.enum(["", "draft", "scheduled", "sending", "sent", "cancelled"]).catch(""),
  q: z.string().max(100).catch(""),
  searchIn: z.enum(["all", "subject", "body"]).catch("all"),
  building: z.union([z.literal(""), z.guid()]).catch(""),
  period: z.enum(["", "month", "quarter", "year"]).catch(""),
  audience: z.enum(["", "tenants", "mandants"]).catch(""),
  sort: z.enum(["", "subject", "status"]).catch(""),
  direction: z.enum(["asc", "desc"]).catch("asc"),
  perPage: z.union([z.literal(25), z.literal(50), z.literal(100)]).catch(25),
});

export type CampaignFilters = z.infer<typeof filtersSchema>;

export const readCampaignFilters = (saved: SavedViewFilters): CampaignFilters => filtersSchema.parse(saved);
