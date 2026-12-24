import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../viewmodels/team_lists_viewmodels.dart';

class const _Stat({
  required final String label,
  required final int value,
  required final IconData icon,
  required final Color color,
}) {}

/// Onglet « Stats » : quatre groupes de chiffres en trois colonnes.
class const TeamStatsView({super.key, required final TeamOverview overview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final stats = overview.stats;
    final groups = <(String, List<_Stat>)>[
      (
        'Services',
        [
          _Stat(
            label: 'Total',
            value: stats.servicesTotal,
            icon: PlancheIcons.clock,
            color: PlancheColors.accentDark,
          ),
          _Stat(
            label: 'Publiés',
            value: stats.servicesPublished,
            icon: PlancheIcons.checkCircle,
            color: PlancheColors.accent,
          ),
          _Stat(
            label: 'Brouillons',
            value: stats.servicesDraft,
            icon: PlancheIcons.edit,
            color: PlancheColors.warnDark,
          ),
        ],
      ),
      (
        'Affectations',
        [
          _Stat(
            label: 'Total',
            value: stats.assignmentsTotal,
            icon: PlancheIcons.calendar,
            color: PlancheColors.accentDark,
          ),
          _Stat(
            label: 'Cette semaine',
            value: stats.assignmentsInRange,
            icon: PlancheIcons.calendarAdd,
            color: PlancheColors.accent,
          ),
          _Stat(
            label: 'Collab. actifs',
            value: stats.collaboratorsActive,
            icon: PlancheIcons.group,
            color: PlancheColors.muted,
          ),
        ],
      ),
      (
        'Indisponibilités',
        [
          _Stat(
            label: 'Total',
            value: stats.unavailabilitiesTotal,
            icon: PlancheIcons.calendar,
            color: PlancheColors.accentDark,
          ),
          _Stat(
            label: 'En attente',
            value: stats.unavailabilitiesPending,
            icon: PlancheIcons.hourglass,
            color: PlancheColors.warnDark,
          ),
        ],
      ),
      (
        'Agenda de la semaine',
        [
          _Stat(
            label: 'Événements',
            value: overview.eventCount,
            icon: PlancheIcons.flag,
            color: PlancheColors.accentDark,
          ),
          _Stat(
            label: 'Tâches à échéance',
            value: overview.taskCount,
            icon: PlancheIcons.checkCircle,
            color: PlancheColors.accent,
          ),
        ],
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final (title, cells) in groups) ...[
          PlancheSectionHeader(title: title),
          _StatGroup(cells: cells),
        ],
      ],
    );
  }
}

class const _StatGroup({required final List<_Stat> cells})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlancheColors.line,
        borderRadius: BorderRadius.circular(PlancheLayout.radius),
        border: Border.all(color: PlancheColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PlancheLayout.radius - 1),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 1,
            children: [
              for (final cell in cells)
                Expanded(
                  child: Semantics(
                    container: true,
                    label: '${cell.label} : ${cell.value}',
                    excludeSemantics: true,
                    child: Container(
                      color: PlancheColors.white,
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Icon(cell.icon, size: 18, color: cell.color),
                          Text(
                            '${cell.value}',
                            style: TextStyle(
                              fontSize: 20,
                              height: 28 / 20,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: cell.color,
                            ),
                          ),
                          Text(
                            cell.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: PlancheText.label.copyWith(
                              color: PlancheColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
