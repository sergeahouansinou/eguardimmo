import 'package:flutter/widgets.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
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
) {
  departure('departure', 'Nettoyage départ', 'Départ'),
  stay('stay', 'Nettoyage séjour', 'Séjour'),
  deep('deep', 'Nettoyage profond', 'Profond'),
  turndown('turndown', 'Couverture', 'Couverture'),
  inspection('inspection', 'Inspection', 'Inspection');

  Color get color => switch (this) {
    departure => EgBrightness.pick(
      const Color(0xFF145A6B),
      EgTokens.darkActionOnSubtle,
    ),
    stay => EgBrightness.pick(
      const Color(0xFF145A6B),
      EgTokens.darkActionOnSubtle,
    ),
    deep => EgBrightness.pick(
      const Color(0xFF1A6F84),
      EgTokens.darkActionOnSubtle,
    ),
    turndown => EgBrightness.pick(
      const Color(0xFF334349),
      EgTokens.darkTextMuted,
    ),
    inspection => EgBrightness.pick(
      const Color(0xFF0B2E38),
      EgTokens.darkTextMuted,
    ),
  };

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
  final PlancheTone entretiensTone,
) {
  low('low', 'Basse', PlancheTone.neutral),
  normal('normal', 'Normale', PlancheTone.ok),
  high('high', 'Haute', PlancheTone.warning),
  urgent('urgent', 'Urgente', PlancheTone.danger);

  Color get color => switch (this) {
    low => EgBrightness.pick(const Color(0xFF334349), EgTokens.darkTextMuted),
    normal => EgBrightness.pick(
      const Color(0xFF145A6B),
      EgTokens.darkActionOnSubtle,
    ),
    high => EgBrightness.pick(const Color(0xFF0B2E38), EgTokens.darkTextMuted),
    urgent => EgBrightness.pick(
      const Color(0xFFB42318),
      EgTokens.darkTextDanger,
    ),
  };

  static CleaningPriority parse(String value) {
    for (final priority in values) {
      if (priority.key == value) return priority;
    }
    throw FormatException('Priorité de ménage inconnue : $value');
  }
}

enum RoomCondition(final String key, final String label, final IconData icon) {
  clean('clean', 'Propre', PlancheIcons.checkCircle),
  dirty('dirty', 'Sale', PlancheIcons.closeCircle),
  inspected('inspected', 'Inspecté', PlancheIcons.eye),
  outOfService('out_of_service', 'Hors service', PlancheIcons.wrench),
  unavailable('unavailable', 'Indisponible', PlancheIcons.forbidden);

  Color get color => switch (this) {
    clean => EgBrightness.pick(
      const Color(0xFF145A6B),
      EgTokens.darkActionOnSubtle,
    ),
    dirty => EgBrightness.pick(
      const Color(0xFFB42318),
      EgTokens.darkTextDanger,
    ),
    inspected => EgBrightness.pick(
      const Color(0xFF145A6B),
      EgTokens.darkActionOnSubtle,
    ),
    outOfService => EgBrightness.pick(
      const Color(0xFF0B2E38),
      EgTokens.darkTextMuted,
    ),
    unavailable => EgBrightness.pick(
      const Color(0xFF334349),
      EgTokens.darkTextMuted,
    ),
  };

  static RoomCondition parse(String value) {
    for (final condition in values) {
      if (condition.key == value) return condition;
    }
    throw FormatException('Condition de chambre inconnue : $value');
  }
}
