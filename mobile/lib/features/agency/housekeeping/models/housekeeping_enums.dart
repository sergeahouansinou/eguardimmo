import 'package:flutter/widgets.dart';

import '../../shared/planche/planche.dart';

enum CleaningStatus(
  final String key,
  final String label,
  final PlancheTone tone,
) {
  pending('pending', 'En attente', PlancheTone.warning),
  inProgress('in_progress', 'En cours', PlancheTone.info),
  completed('completed', 'Terminé', PlancheTone.ok),
  inspected('inspected', 'Inspecté', PlancheTone.ok),
  cancelled('cancelled', 'Annulé', PlancheTone.danger);

  static CleaningStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut de ménage inconnu : $value');
  }

  bool get isDone => this == completed || this == inspected;
}

enum CleaningType(
  final String key,
  final String label,
  final String shortLabel,
  final Color color,
) {
  departure('departure', 'Nettoyage départ', 'Départ', Color(0xFF145A6B)),
  stay('stay', 'Nettoyage séjour', 'Séjour', Color(0xFF145A6B)),
  deep('deep', 'Nettoyage profond', 'Profond', Color(0xFF1A6F84)),
  turndown('turndown', 'Couverture', 'Couverture', Color(0xFF334349)),
  inspection('inspection', 'Inspection', 'Inspection', Color(0xFF0B2E38));

  static CleaningType parse(String value) {
    for (final type in values) {
      if (type.key == value) return type;
    }
    throw FormatException('Type de nettoyage inconnu : $value');
  }

  PlancheTone get entretiensTone => switch (this) {
    stay => PlancheTone.info,
    inspection => PlancheTone.warning,
    _ => PlancheTone.neutral,
  };
}

enum CleaningPriority(
  final String key,
  final String label,
  final Color color,
  final PlancheTone entretiensTone,
) {
  low('low', 'Basse', Color(0xFF334349), PlancheTone.neutral),
  normal('normal', 'Normale', Color(0xFF145A6B), PlancheTone.ok),
  high('high', 'Haute', Color(0xFF0B2E38), PlancheTone.warning),
  urgent('urgent', 'Urgente', Color(0xFFB42318), PlancheTone.danger);

  static CleaningPriority parse(String value) {
    for (final priority in values) {
      if (priority.key == value) return priority;
    }
    throw FormatException('Priorité de ménage inconnue : $value');
  }
}

enum RoomCondition(
  final String key,
  final String label,
  final IconData icon,
  final Color color,
) {
  clean('clean', 'Propre', PlancheIcons.checkCircle, Color(0xFF145A6B)),
  dirty('dirty', 'Sale', PlancheIcons.closeCircle, Color(0xFFB42318)),
  inspected('inspected', 'Inspecté', PlancheIcons.eye, Color(0xFF145A6B)),
  outOfService(
    'out_of_service',
    'Hors service',
    PlancheIcons.wrench,
    Color(0xFF0B2E38),
  ),
  unavailable(
    'unavailable',
    'Indisponible',
    PlancheIcons.forbidden,
    Color(0xFF334349),
  );

  static RoomCondition parse(String value) {
    for (final condition in values) {
      if (condition.key == value) return condition;
    }
    throw FormatException('Condition de chambre inconnue : $value');
  }
}
