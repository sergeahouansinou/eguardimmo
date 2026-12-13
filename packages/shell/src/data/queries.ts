'use client';

import { ApiError } from '@eguardimmo/api';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import type { DefaultOptions, UseQueryResult } from '@tanstack/react-query';
import { useSyncExternalStore } from 'react';
import { shellSchema } from './schemas';
import type { ShellData } from './schemas';
import { useShellSource } from './source';

export const shellKeys = {
  data: ['shell', 'data'] as const,
  twoFactor: ['shell', 'two-factor'] as const,
};

export interface ClientQuery<T> {
  data: T | undefined;
  isError: boolean;
  isPending: boolean;
}

const subscribeNothing = () => () => undefined;

// Les données ne sont lues qu'après l'hydratation : une requête résolue avant
// l'hydratation d'un sous-arbre provoquerait sinon un écart serveur/client.
export function useAfterHydration<T>(query: UseQueryResult<T>): ClientQuery<T> {
  const hydrated = useSyncExternalStore(subscribeNothing, () => true, () => false);
  if (!hydrated) return { data: undefined, isError: false, isPending: true };
  return { data: query.data, isError: query.isError, isPending: query.isPending };
}

export interface ShellQuery extends ClientQuery<ShellData> {
  twoFactorRequired: boolean;
}

const LIBRARY_DEFAULT_RETRIES = 3;

export function isTwoFactorRequired(error: unknown): boolean {
  return error instanceof ApiError && error.code === 'two_factor_required';
}

function retryUnlessTwoFactor(fallback: NonNullable<DefaultOptions['queries']>['retry']): (failures: number, error: Error) => boolean {
  return (failures, error) => {
    if (isTwoFactorRequired(error)) return false;
    if (typeof fallback === 'function') return fallback(failures, error);
    if (typeof fallback === 'number') return failures < fallback;
    return fallback ?? failures < LIBRARY_DEFAULT_RETRIES;
  };
}

export function useShellData(): ShellQuery {
  const source = useShellSource();
  const fallback = useQueryClient().getDefaultOptions().queries?.retry;
  const query = useQuery({
    queryKey: shellKeys.data,
    queryFn: async () => shellSchema.parse(await source.shell()),
    retry: retryUnlessTwoFactor(fallback),
  });
  const result = useAfterHydration(query);
  return { ...result, twoFactorRequired: result.isError && isTwoFactorRequired(query.error) };
}

export function useTwoFactorEnabled(): boolean | undefined {
  const source = useShellSource();
  const read = source.twoFactorEnabled;
  const query = useAfterHydration(
    useQuery({
      queryKey: shellKeys.twoFactor,
      queryFn: () => (read ? read() : Promise.reject(new Error('Cette source ne connaît pas l’état de la double authentification.'))),
      enabled: read !== undefined,
    }),
  );
  return query.data;
}

export function useMarkAllNotificationsRead() {
  const source = useShellSource();
  const client = useQueryClient();
  return useMutation({
    mutationFn: () => source.markAllNotificationsRead(),
    onSuccess: () => client.invalidateQueries({ queryKey: shellKeys.data }),
  });
}

export function useCanMarkNotificationRead(): boolean {
  return useShellSource().markNotificationRead !== undefined;
}

export function useMarkNotificationRead() {
  const source = useShellSource();
  const client = useQueryClient();
  return useMutation({
    mutationFn: async (id: string) => {
      if (!source.markNotificationRead) throw new Error('Cette source ne sait pas marquer une notification comme lue.');
      await source.markNotificationRead(id);
    },
    onSuccess: () => client.invalidateQueries({ queryKey: shellKeys.data }),
  });
}
