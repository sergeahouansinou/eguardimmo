'use client';

import { DebtsPage } from './DebtsPage';
import { UnpaidPage } from './UnpaidPage';
import { useGestionNavigation } from '../../locataires/kit';

export function DebtsRoute() {
  return useGestionNavigation().search.get('vue') === 'creances' ? <UnpaidPage /> : <DebtsPage />;
}
