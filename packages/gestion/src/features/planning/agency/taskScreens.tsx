'use client';

import { PlanningTaskDetailPage } from '../tasks/PlanningTaskDetailPage';
import { PlanningTaskFormPage } from '../tasks/PlanningTaskFormPage';

export function AgencyTaskFormPage({ id }: { id?: string }) {
  return <PlanningTaskFormPage id={id} withPriority />;
}

export function AgencyTaskDetailPage({ id }: { id: string }) {
  return <PlanningTaskDetailPage id={id} withPriority />;
}
