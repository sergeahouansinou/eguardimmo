'use client';

import { useGestionNavigation } from '../../../locataires/kit';
import { ExercisesPage } from '../ExercisesPage';
import { AgencyExercisesPage } from './StatementsOverviewPage';

export function AgencyExercisesRoute() {
  return useGestionNavigation().search.get('vue') === 'exercices' ? <ExercisesPage /> : <AgencyExercisesPage />;
}
