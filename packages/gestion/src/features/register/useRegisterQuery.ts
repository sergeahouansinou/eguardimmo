'use client';

import { useAfterHydration } from '@eguardimmo/shell';
import { keepPreviousData, useQuery } from '@tanstack/react-query';

export function useRegisterQuery<T>(key: readonly unknown[], load: () => Promise<T>) {
  const query = useQuery({ queryKey: key, queryFn: load, retry: false, placeholderData: keepPreviousData });
  const settled = useAfterHydration(query);
  return { ...settled, refetch: () => { void query.refetch(); } };
}
