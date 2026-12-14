'use client';

import { SavedViews } from '@eguardimmo/shell';
import { ListCard, ListFooter, ListTabs, PageHeader, useSelection } from '@eguardimmo/ui';
import { Plus } from 'lucide-react';
import { useState } from 'react';
import { useDebounced } from '../../finances/invoicing/useDebounced';
import { LinkButton, NoRows, useGestionNavigation, useNotify } from '../../locataires/kit';
import { ActionError, QueryState } from '../../orgapi';
import { useCompleteTask, useTasks } from '../hooks';
import { TASK_LIST_TABS } from '../model';
import type { PlanningTask, TaskListTab } from '../model';
import { taskPaths } from '../taskPaths';
import { useTaskChoices } from '../tasks/choices';
import { useTaskPermissions } from '../tasks/permissions';
import { useRetryPlanning } from '../tasks/retry';
import { AgencyTasksTable, TASK_COLUMNS } from './AgencyTasksTable';
import { TasksFilterBar } from './TasksFilterBar';
import { TasksSelectionBar } from './TasksSelectionBar';
import { DEFAULT_TASK_CRITERIA, isRangeInvalid, readTaskCriteria, toTaskQuery } from './tasksCriteria';
import type { TaskCriteria } from './tasksCriteria';

const TAB_LABELS: Record<TaskListTab, string> = { mine: 'Mes tâches', team: 'Toute l’équipe', overdue: 'En retard', done: 'Terminées' };

export function AgencyTasksPage() {
  const { Link } = useGestionNavigation();
  const permissions = useTaskPermissions();
  const choices = useTaskChoices();
  const retry = useRetryPlanning();
  const notify = useNotify();
  const complete = useCompleteTask();
  const [criteria, setCriteria] = useState(DEFAULT_TASK_CRITERIA);
  const [page, setPage] = useState(1);
  const [perPage, setPerPage] = useState(25);
  const [columns, setColumns] = useState(() => TASK_COLUMNS.map((column) => column.value));
  const [failure, setFailure] = useState<unknown>(null);
  const q = useDebounced(criteria.q, 300);
  const rangeInvalid = isRangeInvalid(criteria);
  const tasks = useTasks(toTaskQuery({ ...criteria, q }, page, perPage), !rangeInvalid);
  const items = tasks.data?.items ?? [];
  const totals = tasks.data?.totals;
  const tabs = tasks.data?.tabs;
  const selection = useSelection(permissions.write ? items.filter((task) => task.status === 'open').map((task) => task.id) : []);

  const change = (patch: Partial<TaskCriteria>) => {
    setCriteria((current) => ({ ...current, ...patch }));
    setPage(1);
    selection.clear();
  };
  const goTo = (next: number) => {
    setPage(next);
    selection.clear();
  };

  const finish = async (task: PlanningTask) => {
    setFailure(null);
    try {
      await complete.mutateAsync(task.id);
      notify({ title: 'Tâche terminée' });
    } catch (error) {
      setFailure(error);
    }
  };

  const filtered = JSON.stringify(criteria) !== JSON.stringify(DEFAULT_TASK_CRITERIA) || page > 1;
  const body = () => {
    if (rangeInvalid) return <p role="alert" className="px-4 py-6 text-body text-fg-danger">Période invalide : la date de fin doit être postérieure à la date de début.</p>;
    if (tasks.data === undefined) return <QueryState query={tasks} label="Chargement des tâches" title="Impossible de charger les tâches" onRetry={retry} />;
    if (items.length === 0) return <NoRows>{filtered ? 'Aucune tâche ne correspond à ces filtres.' : 'Aucune tâche pour le moment. Créez la première.'}</NoRows>;
    return <AgencyTasksTable rows={items} visible={columns} selection={selection} permissions={permissions} choices={choices} onComplete={(task) => { void finish(task); }} />;
  };

  return (
    <>
      <PageHeader
        Link={Link}
        breadcrumb={[{ label: 'Suivi' }, { label: 'Tâches' }]}
        title="Tâches"
        count={tabs?.team}
        subtitle="Ce qu’il reste à faire, par personne et par échéance. Les relances et rapprochements en attente y arrivent seuls."
        actions={permissions.write ? <LinkButton href={taskPaths.create} variant="primary" icon={Plus}>Nouvelle tâche</LinkButton> : null}
      />
      <ListCard aria-label="Liste des tâches">
        <ListTabs
          label="Filtrer les tâches"
          value={criteria.tab}
          onValueChange={(value) => { change({ tab: TASK_LIST_TABS.find((tab) => tab === value) ?? 'team' }); }}
          tabs={TASK_LIST_TABS.map((value) => ({ value, label: TAB_LABELS[value], count: tabs?.[value] }))}
          end={<SavedViews screen="taches" filters={criteria} onApply={(saved) => { change(readTaskCriteria(saved)); }} />}
        >
          <TasksFilterBar criteria={criteria} onChange={change} total={totals?.total} memberOptions={choices.memberOptions} propertyOptions={choices.propertyOptions} columns={columns} onColumnsChange={setColumns} />
          {permissions.write ? <TasksSelectionBar ids={selection.selectedIds} assigneeOptions={choices.memberOptions} onDone={selection.clear} onClear={selection.clear} /> : null}
          {failure === null ? null : <div className="px-4 py-2"><ActionError title="Tâche non terminée" error={failure} /></div>}
          {body()}
          {totals === undefined || items.length === 0 ? null : (
            <ListFooter
              summary={`Affichage de ${String((totals.page - 1) * totals.perPage + 1)} à ${String((totals.page - 1) * totals.perPage + items.length)} sur ${String(totals.total)}`}
              pageSize={perPage}
              onPageSizeChange={(size) => { setPerPage(size); goTo(1); }}
              page={totals.page}
              hasPrevious={totals.page > 1}
              hasNext={totals.page < totals.lastPage}
              onPrevious={() => { goTo(totals.page - 1); }}
              onNext={() => { goTo(totals.page + 1); }}
            />
          )}
        </ListTabs>
      </ListCard>
    </>
  );
}
