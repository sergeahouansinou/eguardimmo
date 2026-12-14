'use client';

import type { Query } from '@eguardimmo/api';
import { useAfterHydration } from '@eguardimmo/shell';
import { keepPreviousData, useInfiniteQuery, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { BIENS_ROOT } from '../../queryRoots';
import { usePortfolioSource } from './source';

export const portfolioKeys = {
  list: (query: Query) => [...BIENS_ROOT, 'portfolio', query] as const,
  unit: (id: string) => [...BIENS_ROOT, 'portfolio-unit', id] as const,
  photos: (id: string) => [...BIENS_ROOT, 'portfolio-photos', id] as const,
  documents: (id: string) => [...BIENS_ROOT, 'portfolio-documents', id] as const,
};

function useHydratedQuery<T>(key: readonly unknown[], load: () => Promise<T>, keep = false) {
  const query = useQuery({ queryKey: key, queryFn: load, retry: false, ...(keep ? { placeholderData: keepPreviousData } : {}) });
  const state = useAfterHydration(query);
  return { ...state, refetch: () => { void query.refetch(); } };
}

export function usePortfolio(query: Query) {
  const source = usePortfolioSource();
  return useHydratedQuery(portfolioKeys.list(query), () => source.portfolio(query), true);
}

export function usePortfolioUnit(id: string) {
  const source = usePortfolioSource();
  return useHydratedQuery(portfolioKeys.unit(id), () => source.unit(id));
}

export function useUnitPhotos(id: string) {
  const source = usePortfolioSource();
  return useHydratedQuery(portfolioKeys.photos(id), () => source.photos(id));
}

export function usePhotoActions(id: string) {
  const source = usePortfolioSource();
  const client = useQueryClient();
  const refresh = () => client.invalidateQueries({ queryKey: BIENS_ROOT });
  return {
    add: useMutation({ mutationFn: (files: File[]) => source.addPhotos(id, files), onSettled: refresh }),
    setCover: useMutation({ mutationFn: (photoId: string) => source.setPhotoCover(id, photoId), onSuccess: refresh }),
    remove: useMutation({ mutationFn: (photoId: string) => source.deletePhoto(id, photoId), onSuccess: refresh }),
  };
}

export function useUnitDocuments(id: string) {
  const source = usePortfolioSource();
  const result = useInfiniteQuery({
    queryKey: portfolioKeys.documents(id),
    queryFn: ({ pageParam }) => source.documents(id, pageParam),
    initialPageParam: null as string | null,
    getNextPageParam: (last) => last.nextCursor,
    retry: false,
  });
  return {
    items: result.data?.pages.flatMap((page) => page.items) ?? [],
    isPending: result.isPending,
    isError: result.isError,
    hasMore: result.hasNextPage,
    loadingMore: result.isFetchingNextPage,
    loadMore: () => { void result.fetchNextPage(); },
    refetch: () => { void result.refetch(); },
  };
}

export function useDebounced<T>(value: T, delayMs = 300): T {
  const [settled, setSettled] = useState(value);
  useEffect(() => {
    const timer = setTimeout(() => { setSettled(value); }, delayMs);
    return () => { clearTimeout(timer); };
  }, [value, delayMs]);
  return settled;
}
