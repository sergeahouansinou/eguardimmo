'use client';

import { createContext, use } from 'react';
import type { ReactNode } from 'react';
import type { ShellCounts } from '../data/schemas';

export interface SearchScope {
  id: string;
  label: string;
}

export interface ShellChrome {
  brand: string;
  spaceTag: string;
  createLabel: string;
  searchPrompt: string;
  searchScopes?: readonly SearchScope[];
  counts?: ShellCounts;
}

const ChromeContext = createContext<ShellChrome | null>(null);

export function ShellChromeProvider({ chrome, children }: { chrome: ShellChrome; children: ReactNode }) {
  return <ChromeContext value={chrome}>{children}</ChromeContext>;
}

export function useShellChrome(): ShellChrome | null {
  return use(ChromeContext);
}
