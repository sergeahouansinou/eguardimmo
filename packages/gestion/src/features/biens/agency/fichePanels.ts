'use client';

import { createContext } from 'react';

export type FicheTab = 'summary' | 'payments' | 'documents' | 'interventions' | 'history';

export const FicheTabContext = createContext<((tab: FicheTab) => void) | null>(null);

export const TAB_BY_SECTION: Readonly<Record<string, FicheTab>> = { '': 'summary', finances: 'payments', documents: 'documents' };
