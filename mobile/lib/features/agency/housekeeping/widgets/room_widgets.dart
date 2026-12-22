import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/housekeeping_enums.dart';
import '../models/housekeeping_room.dart';

/// Pastille de filtre des chambres de « Ménage » (`.pil`) : icône et compte
/// dans la couleur de la condition, touchée une seconde fois elle se relâche.
class const ConditionPill(
  final RoomCondition condition,
  final int count, {
  super.key,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = '$count ${condition.label}';
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: selected
                    ? PlancheColors.accentSoft
                    : PlancheColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? condition.color : PlancheColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  Icon(condition.icon, size: 15, color: condition.color),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: condition.color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _GroupLabel(final String text, {final Color? color})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8, top: 4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          height: 18 / 13,
          fontWeight: FontWeight.w600,
          color: color ?? PlancheColors.text,
        ),
      ),
    ),
  );
}

List<(RoomCondition, List<CleaningRoom>)> groupRooms(
  List<CleaningRoom> rooms,
) => [
  for (final condition in RoomCondition.values)
    if (rooms.where((room) => room.condition == condition).toList()
        case final group when group.isNotEmpty)
      (condition, group),
];

/// Chambres groupées par condition de « Ménage » (`.lv` et `.rc`).
class const MenageRoomGroups(final List<CleaningRoom> rooms, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final (condition, group) in groupRooms(rooms)) ...[
          _GroupLabel(
            '${condition.label} (${group.length})',
            color: condition.color,
          ),
          PlancheRegister(
            children: [
              for (final room in group)
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    spacing: 10,
                    children: [
                      const PlancheThumb(),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              room.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PlancheText.t1.copyWith(fontSize: 13),
                            ),
                            if (room.subtitle case final sub?)
                              Text(
                                sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PlancheText.t3,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Synthèse des conditions d'« Entretiens » (`.pill`) puis groupes (`.rb`, `.rm`).
class const EntretienRoomGroups(final List<CleaningRoom> rooms, {super.key})
    extends StatelessWidget {
  static PlancheTone _tone(RoomCondition condition) => switch (condition) {
    RoomCondition.clean => PlancheTone.ok,
    RoomCondition.dirty => PlancheTone.danger,
    RoomCondition.inspected => PlancheTone.info,
    RoomCondition.outOfService => PlancheTone.warning,
    RoomCondition.unavailable => PlancheTone.neutral,
  };

  static IconData _icon(RoomCondition condition) => switch (condition) {
    RoomCondition.clean => PlancheIcons.checkCircleFill,
    RoomCondition.dirty => PlancheIcons.clearCircleFill,
    _ => condition.icon,
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final condition in RoomCondition.values)
              PlancheBadge(
                label:
                    '${rooms.where((r) => r.condition == condition).length} ${condition.label}',
                tone: _tone(condition),
                icon: _icon(condition),
              ),
          ],
        ),
        for (final (condition, group) in groupRooms(rooms)) ...[
          _GroupLabel('${condition.label} (${group.length})'),
          PlancheRegister(
            children: [
              for (final room in group)
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Row(
                        spacing: 6,
                        children: [
                          Icon(
                            PlancheIcons.bed,
                            size: 16,
                            color: _tone(condition).foreground,
                          ),
                          Expanded(
                            child: Text(
                              room.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PlancheText.t1.copyWith(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        room.subtitle ?? 'Aucun nettoyage prévu',
                        style: PlancheText.t3,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
