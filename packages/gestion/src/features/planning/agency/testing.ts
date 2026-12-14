import * as api from '../api/fixtures';

export const agencyTask = {
  ...api.task,
  priority: 'urgent',
  assignee: { user_id: api.IDS.colleague, name: 'Alex Dupont' },
  lease_id: api.IDS.lease,
  unit_id: api.IDS.unit,
  property: { id: api.IDS.property, name: 'Résidence des Lilas' },
  unit: { id: api.IDS.unit, reference: 'Apt 7' },
  tenants: [{ id: api.IDS.party, name: 'Louis Petit' }],
};

export const agencyDoneTask = {
  ...agencyTask,
  id: api.IDS.taskDone,
  title: 'Envoyer le relevé',
  status: 'done',
  is_overdue: false,
  priority: 'low',
  done_at: '2026-03-19T10:15:00+01:00',
  done_by_user_id: api.IDS.user,
  lock_version: 2,
};

export const agencyTaskPage = (tasks: readonly unknown[], { total = tasks.length, page = 1, lastPage = 1 }: { total?: number; page?: number; lastPage?: number } = {}) => ({
  data: tasks,
  meta: {
    has_more: page < lastPage,
    next_cursor: null,
    page,
    per_page: 25,
    total,
    last_page: lastPage,
    tabs: { mine: 3, team: 6, overdue: 0, done: 1, open: 5 },
  },
});
