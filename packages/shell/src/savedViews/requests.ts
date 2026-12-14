import type { ApiClient } from '@eguardimmo/api';
import { z } from 'zod';
import { savedViewSchema } from './model';
import type { NewSavedView, SavedView, SavedViewFilters, SavedViewScreen } from './model';

const listSchema = z.object({ data: z.array(savedViewSchema) });
const oneSchema = z.object({ data: savedViewSchema });

const base = (organizationId: string) => `/api/v1/org/${organizationId}/saved-views`;

function toSavedView(raw: z.infer<typeof savedViewSchema>): SavedView {
  return {
    id: raw.id,
    name: raw.name,
    filters: Array.isArray(raw.filters) ? {} : raw.filters,
    isShared: raw.is_shared,
    canEdit: raw.can_edit,
  };
}

export async function listSavedViews(client: ApiClient, organizationId: string, screen: SavedViewScreen): Promise<SavedView[]> {
  return listSchema.parse(await client.get(base(organizationId), { screen })).data.map(toSavedView);
}

export async function createSavedView(client: ApiClient, organizationId: string, view: NewSavedView): Promise<SavedView> {
  const body = { screen: view.screen, name: view.name, filters: view.filters, is_shared: view.isShared };
  return toSavedView(oneSchema.parse(await client.post(base(organizationId), body)).data);
}

export async function updateSavedViewFilters(client: ApiClient, organizationId: string, id: string, filters: SavedViewFilters): Promise<SavedView> {
  return toSavedView(oneSchema.parse(await client.patch(`${base(organizationId)}/${encodeURIComponent(id)}`, { filters })).data);
}

export async function deleteSavedView(client: ApiClient, organizationId: string, id: string): Promise<void> {
  await client.delete(`${base(organizationId)}/${encodeURIComponent(id)}`);
}
