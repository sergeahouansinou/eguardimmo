'use client';

import type { ReactNode } from 'react';
import { DebtSheetPage } from './DebtSheetPage';
import { useGestionNavigation } from '../../locataires/kit';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function DebtSheetRoute({ id, fallback }: { id: string; fallback: ReactNode }) {
  const partyId = useGestionNavigation().search.get('locataire');
  return partyId !== null && UUID.test(partyId) ? <DebtSheetPage partyId={partyId} leaseId={id} /> : <>{fallback}</>;
}
