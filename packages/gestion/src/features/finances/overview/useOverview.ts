import { useAfterHydration } from '@eguardimmo/shell';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { useState } from 'react';

export interface Overview<T> {
  data: T | undefined;
  isPending: boolean;
  error: Error | null;
  retry: () => void;
}

export function useOverview<T>(key: readonly unknown[], load: () => Promise<T>): Overview<T> {
  const query = useQuery<T>({ queryKey: key, queryFn: load, retry: false, placeholderData: keepPreviousData });
  const settled = useAfterHydration(query);
  const [kept, setKept] = useState<T>();
  if (settled.data !== undefined && settled.data !== kept) setKept(() => settled.data);
  return {
    data: settled.data ?? kept,
    isPending: settled.isPending,
    error: settled.isError ? query.error : null,
    retry: () => { void query.refetch(); },
  };
}
