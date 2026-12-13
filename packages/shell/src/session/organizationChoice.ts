import type { OrganizationProfile } from '@eguardimmo/api';

export const ORGANIZATION_PARAM = 'organisation';

const storageKey = (kind: OrganizationProfile['kind']) => `eg-organisation-${kind}`;

export function requestedOrganization(kind: OrganizationProfile['kind']): string | null {
  if (typeof window === 'undefined') return null;
  const fromUrl = new URL(window.location.href).searchParams.get(ORGANIZATION_PARAM);
  if (fromUrl) return fromUrl;
  try {
    return window.localStorage.getItem(storageKey(kind));
  } catch {
    return null;
  }
}

export function rememberOrganization(kind: OrganizationProfile['kind'], organization: string): void {
  try {
    window.localStorage.setItem(storageKey(kind), organization);
  } catch {
    return;
  }
}

export function forgetOrganizationParam(): void {
  const url = new URL(window.location.href);
  if (!url.searchParams.has(ORGANIZATION_PARAM)) return;
  url.searchParams.delete(ORGANIZATION_PARAM);
  window.history.replaceState(window.history.state, '', url);
}

export function chooseOrganization(organizations: readonly OrganizationProfile[], requested: string | null): OrganizationProfile | null {
  return organizations.find((candidate) => candidate.organization === requested) ?? organizations[0] ?? null;
}
