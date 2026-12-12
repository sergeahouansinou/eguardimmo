'use client';

import { useEffect, useRef, useState } from 'react';
import type { DataSearch, SearchOutcome } from '../config/types';

export const MIN_QUERY_LENGTH = 2;
const DEBOUNCE_MS = 250;

export type DataSearchState =
  | { status: 'idle' }
  | { status: 'loading' }
  | { status: 'done'; outcome: SearchOutcome }
  | { status: 'error' };

export function useDataSearch(search: DataSearch | undefined, query: string): DataSearchState {
  const [state, setState] = useState<DataSearchState>({ status: 'idle' });
  const latest = useRef(0);
  const term = query.trim();
  const active = search !== undefined && term.length >= MIN_QUERY_LENGTH;

  useEffect(() => {
    const ticket = ++latest.current;
    if (!active) {
      setState({ status: 'idle' });
      return;
    }
    setState({ status: 'loading' });
    const timer = setTimeout(() => {
      search(term).then(
        (outcome) => {
          if (ticket === latest.current) setState({ status: 'done', outcome });
        },
        () => {
          if (ticket === latest.current) setState({ status: 'error' });
        },
      );
    }, DEBOUNCE_MS);
    return () => { clearTimeout(timer); };
  }, [active, search, term]);

  return state;
}
