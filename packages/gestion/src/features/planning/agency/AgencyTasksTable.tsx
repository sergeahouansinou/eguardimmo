'use client';

import { Avatar, Badge, Icon, SelectAllCell, SelectCell, Table, TableBody, TableCell, TableHead, TableHeaderCell, TableRow } from '@eguardimmo/ui';
import type { Selection } from '@eguardimmo/ui';
import { ArrowUp, CheckCircle2, Eye, Pencil } from 'lucide-react';
import type { ReactNode } from 'react';
import { initialsFrom } from '../../locataires/agency/format';
import { ActionMenu } from '../../locataires/kit/ActionMenu';
import type { ActionItem } from '../../locataires/kit/ActionMenu';
import { formatDateFr } from '../../locataires/kit/dates';
import { useGestionNavigation } from '../../locataires/kit/navigation';
import type { PlanningTask } from '../model';
import { taskPaths } from '../taskPaths';
import type { useTaskChoices } from '../tasks/choices';
import { taskPriorityBadge, taskStatusBadge } from '../tasks/labels';
import type { TaskPermissions } from '../tasks/permissions';

export const TASK_COLUMNS = [
  { value: 'title', label: 'Tâche', locked: true },
  { value: 'link', label: 'Lié à' },
  { value: 'due', label: 'Échéance' },
  { value: 'assignee', label: 'Assignée à' },
  { value: 'priority', label: 'Priorité' },
  { value: 'status', label: 'État' },
];

export interface AgencyTasksTableProps {
  rows: readonly PlanningTask[];
  visible: readonly string[];
  selection: Selection;
  permissions: TaskPermissions;
  choices: ReturnType<typeof useTaskChoices>;
  onComplete: (task: PlanningTask) => void;
}

const linkClass = 'text-action-on-subtle underline-offset-2 hover:underline';

export function AgencyTasksTable({ rows, visible, selection, permissions, choices, onComplete }: AgencyTasksTableProps) {
  const { Link, push } = useGestionNavigation();
  const columns = TASK_COLUMNS.filter((column) => column.locked === true || visible.includes(column.value));

  const linked = (task: PlanningTask): ReactNode => {
    if (task.propertyId === null && task.unitId === null && task.leaseId === null) return '—';
    const tenants = task.tenants?.map((tenant) => tenant.name).join(', ');
    return (
      <span className="flex flex-col gap-0.5">
        <span className="flex flex-wrap items-center gap-x-1">
          {task.leaseId === null ? null : <Link href={taskPaths.lease(task.leaseId)} className={linkClass}>{tenants === undefined || tenants === '' ? choices.leaseLabel(task.leaseId) : tenants}</Link>}
          {task.leaseId !== null && task.unitId !== null ? <span aria-hidden="true">·</span> : null}
          {task.unitId === null ? null : <Link href={taskPaths.unit(task.unitId)} className={linkClass}>{task.unit?.reference ?? 'Lot'}</Link>}
        </span>
        {task.propertyId === null ? null : <Link href={taskPaths.property(task.propertyId)} className={`${linkClass} text-caption`}>{task.property?.name ?? choices.propertyName(task.propertyId)}</Link>}
      </span>
    );
  };

  const assignee = (task: PlanningTask): ReactNode => {
    if (task.assigneeUserId === null) return <span className="text-fg-subtle">Non assignée</span>;
    const name = task.assigneeName ?? choices.assigneeLabel(task);
    return (
      <span className="flex items-center gap-2">
        <Avatar initials={initialsFrom(name)} size="sm" />
        {name}
        {task.assigneeActive === false ? <Badge tone="warning">Inactif</Badge> : null}
      </span>
    );
  };

  const cell = (task: PlanningTask, column: string): ReactNode => {
    if (column === 'title') return <Link href={taskPaths.detail(task.id)} className="font-semibold text-fg hover:underline [overflow-wrap:anywhere]">{task.title}</Link>;
    if (column === 'link') return linked(task);
    if (column === 'due') {
      return (
        <span className="flex flex-wrap items-center gap-2 whitespace-nowrap">
          {formatDateFr(task.dueOn)}
          {task.isOverdue ? <Badge tone="danger">En retard</Badge> : null}
        </span>
      );
    }
    if (column === 'assignee') return assignee(task);
    if (column === 'priority') return task.priority === undefined ? '—' : <Badge tone={taskPriorityBadge[task.priority].tone}>{taskPriorityBadge[task.priority].label}</Badge>;
    const status = taskStatusBadge[task.status];
    return <Badge tone={task.status === 'open' ? 'warning' : status.tone}>{status.label}</Badge>;
  };

  const actions = (task: PlanningTask): ActionItem[] => [
    { id: 'open', label: 'Ouvrir la fiche', icon: Eye, onSelect: () => { push(taskPaths.detail(task.id)); } },
    ...(task.status === 'open' && permissions.write ? [{ id: 'edit', label: 'Modifier', icon: Pencil, onSelect: () => { push(taskPaths.edit(task.id)); } }] : []),
    ...(task.status === 'open' && permissions.progress ? [{ id: 'complete', label: 'Terminer', icon: CheckCircle2, onSelect: () => { onComplete(task); } }] : []),
  ];

  return (
    <Table density="list" aria-label="Tâches" scrollLabel="Tâches, défilement horizontal">
      <TableHead>
        <TableRow>
          {permissions.write ? <SelectAllCell state={selection.state} onToggle={selection.toggleAll} label="Sélectionner toutes les tâches ouvertes de la page" /> : null}
          {columns.map((column) =>
            column.value === 'due' ? (
              <TableHeaderCell key={column.value} aria-sort="ascending">
                <span className="inline-flex items-center gap-1 text-action-on-subtle">
                  {column.label}
                  <Icon icon={ArrowUp} size={14} />
                </span>
              </TableHeaderCell>
            ) : (
              <TableHeaderCell key={column.value}>{column.label}</TableHeaderCell>
            ),
          )}
          <TableHeaderCell numeric>
            <span className="sr-only">Actions</span>
          </TableHeaderCell>
        </TableRow>
      </TableHead>
      <TableBody>
        {rows.map((task) => (
          <TableRow key={task.id} selected={selection.isSelected(task.id)}>
            {!permissions.write ? null : task.status === 'open' ? (
              <SelectCell checked={selection.isSelected(task.id)} onToggle={() => { selection.toggle(task.id); }} label={`Sélectionner la tâche ${task.title}`} />
            ) : (
              <TableCell />
            )}
            {columns.map((column) => (
              <TableCell key={column.value}>{cell(task, column.value)}</TableCell>
            ))}
            <TableCell numeric>
              <ActionMenu label={`Plus d’actions, ${task.title}`} items={actions(task)} />
            </TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
