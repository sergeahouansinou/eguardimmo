import '../../../../../../core/display/list_display_options.dart';
import '../models/exercise.dart';

final exercisesDisplay = ListDisplaySpec<Exercise>(
  screenId: 'argent.regularisations',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'periode',
      label: 'Période',
      compare: (a, b) => a.periodStart.compareTo(b.periodStart),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'statut',
      label: 'Statut',
      compare: (a, b) => a.status.index.compareTo(b.status.index),
      ascendingLabel: 'Du brouillon à l’émis',
      descendingLabel: 'De l’émis au brouillon',
    ),
  ],
);
