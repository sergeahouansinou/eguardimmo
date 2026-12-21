import '../../../../core/display/list_display_options.dart';
import '../models/planning_enums.dart';
import '../models/planning_task.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

final tasksDisplay = ListDisplaySpec<PlanningTask>(
  screenId: 'agence.taches',
  sorts: [
    SortOption(
      id: 'echeance',
      label: 'Échéance',
      compare: (a, b) => a.dueOn.compareTo(b.dueOn),
      ascendingLabel: 'Les plus proches d’abord',
      descendingLabel: 'Les plus lointaines d’abord',
    ),
    SortOption(
      id: 'priorite',
      label: 'Priorité',
      compare: (a, b) => a.priority.rank.compareTo(b.priority.rank),
      ascendingLabel: 'Les plus urgentes d’abord',
      descendingLabel: 'Les moins urgentes d’abord',
    ),
    SortOption(
      id: 'titre',
      label: 'Titre',
      compare: (a, b) => _text(a.title, b.title),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'priorite',
      label: 'Priorité',
      choices: [
        for (final priority in TaskPriority.values)
          FilterChoice(value: priority.key, label: priority.label),
      ],
      matches: (task, value) => task.priority.key == value,
    ),
  ],
  searchText: (task) => [
    task.title,
    task.propertyName,
    task.unitReference,
    task.assigneeName,
    ...task.tenants.map((tenant) => tenant.name),
  ],
  searchHint: 'Rechercher une tâche…',
);
