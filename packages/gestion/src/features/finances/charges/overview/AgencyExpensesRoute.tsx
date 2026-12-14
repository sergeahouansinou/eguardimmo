'use client';

import { useGestionNavigation } from '../../../locataires/kit';
import { ExpensesPage } from '../ExpensesPage';
import { AgencyExpensesPage } from './ExpensesOverviewPage';

export function AgencyExpensesRoute() {
  return useGestionNavigation().search.get('vue') === 'pieces' ? <ExpensesPage /> : <AgencyExpensesPage />;
}
