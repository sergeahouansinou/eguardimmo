import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/utils/formatters.dart';
import '../../shared/planche/planche.dart';
import '../models/planning_enums.dart';
import '../models/team_enums.dart';
import '../models/team_week.dart';
import 'team_tones.dart';

/// Sélecteur de semaine (`.wk`) : précédente, libellé qui ramène à la semaine
/// en cours, suivante.
class const WeekSelector({
  super.key,
  required final PlanningWeek week,
  required final bool isCurrent,
  required final VoidCallback onPrevious,
  required final VoidCallback onNext,
  required final VoidCallback onToday,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: .5,
            color: EgBrightness.pick(
              const Color(0x2414202A),
              const Color(0x24FFFFFF),
            ),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          spacing: 4,
          children: [
            PlancheHeaderAction(
              icon: PlancheIcons.chevronLeft,
              tooltip: 'Semaine précédente',
              onPressed: onPrevious,
            ),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Revenir à la semaine en cours',
                excludeSemantics: true,
                child: InkWell(
                  onTap: onToday,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          week.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 18 / 13,
                            fontWeight: FontWeight.w600,
                            color: PlancheColors.text,
                          ),
                        ),
                        Text(
                          isCurrent
                              ? 'Semaine en cours'
                              : 'Revenir à aujourd’hui',
                          style: PlancheText.t3.copyWith(
                            color: isCurrent
                                ? PlancheColors.accentDark
                                : PlancheColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            PlancheHeaderAction(
              icon: PlancheIcons.chevron,
              tooltip: 'Semaine suivante',
              onPressed: onNext,
            ),
          ],
        ),
      ),
    );
  }
}

/// Les sept colonnes de la semaine (`.cols`) : une carte blanche par jour,
/// défilement horizontal, cartes empilées par jour.
class const WeekColumns({
  super.key,
  required final WeekPlan plan,
  required final WeekLayer layer,
  required final DateTime today,
  required final ValueChanged<String> onOpenAssignment,
  required final ValueChanged<String> onOpenUnavailability,
  required final ValueChanged<String> onOpenTask,
}) extends StatelessWidget {
  static const columnWidth = 188.0;
  static const height = 430.0;

  @override
  Widget build(BuildContext context) {
    final days = DateFormat('EEE', Formatters.locale);
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(10),
        itemCount: 7,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final day = plan.week.days[index];
          final items = plan.itemsOf(day, layer);
          return _DayColumn(
            label: days.format(day).toUpperCase(),
            date: DateFormat('dd/MM').format(day),
            isToday: day == today,
            items: items,
            onOpenAssignment: onOpenAssignment,
            onOpenUnavailability: onOpenUnavailability,
            onOpenTask: onOpenTask,
          );
        },
      ),
    );
  }
}

class const _DayColumn({
  required final String label,
  required final String date,
  required final bool isToday,
  required final List<WeekItem> items,
  required final ValueChanged<String> onOpenAssignment,
  required final ValueChanged<String> onOpenUnavailability,
  required final ValueChanged<String> onOpenTask,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: WeekColumns.columnWidth,
      decoration: BoxDecoration(
        color: PlancheColors.card,
        borderRadius: BorderRadius.circular(PlancheLayout.radius),
        border: Border.all(color: PlancheColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: '$label $date${isToday ? ', aujourd’hui' : ''}',
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isToday ? PlancheColors.accentSoft : null,
                border: Border(bottom: BorderSide(color: PlancheColors.line)),
              ),
              child: Column(
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      height: 14 / 11,
                      fontWeight: FontWeight.w600,
                      color: isToday
                          ? PlancheColors.accentDark
                          : PlancheColors.text,
                    ),
                  ),
                  Text(
                    date,
                    style: TextStyle(
                      fontSize: 16,
                      height: 22 / 16,
                      fontWeight: FontWeight.w700,
                      color: isToday
                          ? PlancheColors.accentDark
                          : PlancheColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Aucun',
                      style: TextStyle(
                        fontSize: 11,
                        height: 14 / 11,
                        color: PlancheColors.muted,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: PlancheColors.line),
                    itemBuilder: (context, index) => _ItemCard(
                      item: items[index],
                      onOpenAssignment: onOpenAssignment,
                      onOpenUnavailability: onOpenUnavailability,
                      onOpenTask: onOpenTask,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class const _ItemCard({
  required final WeekItem item,
  required final ValueChanged<String> onOpenAssignment,
  required final ValueChanged<String> onOpenUnavailability,
  required final ValueChanged<String> onOpenTask,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    switch (item) {
      case AssignmentItem(:final assignment):
        return _Card(
          title: assignment.service.name,
          lines: [
            _Line(text: assignment.service.hours),
            _Line(
              icon: PlancheIcons.person,
              text: assignment.collaborator.label,
            ),
            if (assignment.notes != null) _Line(text: assignment.notes!),
          ],
          onTap: () => onOpenAssignment(assignment.id),
        );
      case UnavailabilityItem(:final unavailability):
        return _Card(
          title: unavailability.collaborator.label,
          lines: [
            _Line(
              text:
                  '${unavailability.type.label} · ${approvalLabel(approved: unavailability.isApproved)}',
            ),
          ],
          onTap: () => onOpenUnavailability(unavailability.id),
        );
      case EventItem(:final occurrence):
        return _Card(
          icon: switch (occurrence.kind) {
            EventKind.visit => PlancheIcons.home,
            EventKind.appointment => PlancheIcons.people,
            EventKind.deadline => PlancheIcons.flag,
            EventKind.reminder => PlancheIcons.bell,
          },
          title: occurrence.title,
          lines: [
            _Line(
              text:
                  '${occurrence.kind.label} · ${occurrence.allDay || occurrence.startTime == null ? 'Toute la journée' : occurrence.startTime}',
            ),
          ],
        );
      case TaskItem(:final task):
        return _Card(
          icon: PlancheIcons.checkCircle,
          title: task.title,
          lines: const [_Line(text: 'Tâche à échéance')],
          onTap: () => onOpenTask(task.id),
        );
    }
  }
}

class const _Line({final IconData? icon, required final String text}) {}

class const _Card({
  final IconData? icon,
  required final String title,
  required final List<_Line> lines,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          Row(
            spacing: 5,
            children: [
              if (icon != null)
                Icon(icon, size: 13, color: PlancheColors.muted),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w600,
                    color: PlancheColors.text,
                  ),
                ),
              ),
            ],
          ),
          for (final line in lines)
            Row(
              spacing: 5,
              children: [
                if (line.icon != null)
                  Icon(line.icon, size: 13, color: PlancheColors.muted),
                Expanded(
                  child: Text(
                    line.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      height: 14 / 11,
                      color: PlancheColors.text2,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
    if (onTap == null) return body;
    return Semantics(
      button: true,
      label: title,
      child: InkWell(onTap: onTap, child: body),
    );
  }
}
