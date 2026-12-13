import { ApiError } from '@eguardimmo/api';
import type { ApiClient } from '@eguardimmo/api';
import { subscriptionStatusSchema } from '@eguardimmo/shell';
import type { OrganizationSession, ShellData } from '@eguardimmo/shell';
import { z } from 'zod';
import type { GestionSource } from '../data/source';

const meSchema = z.object({ data: z.object({ name: z.string().trim().min(1), email: z.email() }) });
const organizationSchema = z.object({ data: z.object({ name: z.string().trim().min(1) }) });
const subscriptionSchema = z.object({
  data: z.object({
    plan: z.object({ code: z.string().min(1), name: z.string().min(1) }),
    status: subscriptionStatusSchema,
    trial_ends_at: z.iso.datetime({ offset: true }).nullable(),
  }),
});
const ABSENT_SUBSCRIPTION_CODES: ReadonlySet<string> = new Set(['subscription_not_found', 'not_found']);
const securitySchema = z.object({ data: z.object({ two_factor: z.object({ enabled: z.boolean() }) }) });

export const NOTIFICATIONS_UNAVAILABLE_MESSAGE = 'Les notifications ne sont pas encore reliées au serveur.';
export const BUREAU_UNAVAILABLE_MESSAGE = 'L’accueil n’est pas encore relié au serveur.';

function initialsOf(words: readonly string[]): string {
  const first = words[0] ?? '';
  const last = words.length > 1 ? (words[words.length - 1] ?? '') : '';
  return `${Array.from(first)[0] ?? ''}${Array.from(last)[0] ?? ''}`.toUpperCase();
}

async function readSubscription(client: ApiClient, organization: string): Promise<unknown> {
  try {
    return await client.get(`/api/v1/org/${encodeURIComponent(organization)}/subscription`);
  } catch (error) {
    if (error instanceof ApiError && ABSENT_SUBSCRIPTION_CODES.has(error.code)) return null;
    throw error;
  }
}

function toWorkspace(organization: unknown, subscription: unknown, role: string): ShellData['workspace'] {
  const { name } = organizationSchema.parse(organization).data;
  if (subscription === null) return { name, role };
  const { plan, status, trial_ends_at: trialEndsAt } = subscriptionSchema.parse(subscription).data;
  return { name, role, plan: plan.name, subscription: { code: plan.code, name: plan.name, status, trialEndsAt } };
}

function toShellData(me: unknown, organization: unknown, subscription: unknown, role: string): ShellData {
  const user = meSchema.parse(me).data;
  const words = user.name.split(/\s+/);
  return {
    user: { firstName: words[0] ?? user.name, fullName: user.name, initials: initialsOf(words), email: user.email },
    workspace: toWorkspace(organization, subscription, role),
    counts: {},
    notifications: [],
  };
}

export function createApiShellSource(client: ApiClient, session: Pick<OrganizationSession, 'organization'>): GestionSource {
  const { organization: id, role } = session.organization;
  return {
    shell: async () => {
      const [me, organization, subscription] = await Promise.all([
        client.get('/api/v1/me'),
        client.get(`/api/v1/org/${encodeURIComponent(id)}`),
        readSubscription(client, id),
      ]);
      return toShellData(me, organization, subscription, role);
    },
    twoFactorEnabled: async () => securitySchema.parse(await client.get('/api/v1/me/security')).data.two_factor.enabled,
    markAllNotificationsRead: () => Promise.reject(new Error(NOTIFICATIONS_UNAVAILABLE_MESSAGE)),
    bureau: () => Promise.reject(new Error(BUREAU_UNAVAILABLE_MESSAGE)),
  };
}
