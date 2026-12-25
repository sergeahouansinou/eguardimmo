import 'package:flutter/widgets.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../shared/planche/planche.dart';

enum IncidentStatus(
  final String key,
  final String label,
  final String filterLabel,
  final PlancheTone tone,
) {
  pending('pending', 'En attente', 'En attente', PlancheTone.warning),
  inProgress('in_progress', 'En cours', 'En cours', PlancheTone.info),
  resolved('resolved', 'Résolu', 'Résolus', PlancheTone.ok),
  ignored('ignored', 'Ignoré', 'Ignorés', PlancheTone.neutral),
  cancelled('cancelled', 'Annulé', 'Annulés', PlancheTone.danger);

  Color get dot => switch (this) {
    pending => Color(0xFF7FB8C7),
    inProgress => EgBrightness.pick(
      const Color(0xFF1A6F84),
      EgTokens.darkActionOnSubtle,
    ),
    resolved => EgBrightness.pick(
      const Color(0xFF1A6F84),
      EgTokens.darkActionOnSubtle,
    ),
    ignored => EgBrightness.pick(
      const Color(0xFF7F9195),
      EgTokens.darkTextSubtle,
    ),
    cancelled => EgBrightness.pick(
      const Color(0xFFB42318),
      EgTokens.darkTextDanger,
    ),
  };

  static IncidentStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut d’incident inconnu : $value');
  }
}

enum IncidentPriority(
  final String key,
  final String label,
  final PlancheTone tone,
) {
  low('low', 'Faible', PlancheTone.neutral),
  medium('medium', 'Moyen', PlancheTone.warning),
  high('high', 'Élevé', PlancheTone.danger);

  Color get flag => switch (this) {
    low => EgBrightness.pick(const Color(0xFF7F9195), EgTokens.darkTextSubtle),
    medium => Color(0xFF7FB8C7),
    high => EgBrightness.pick(const Color(0xFFB42318), EgTokens.darkTextDanger),
  };

  static IncidentPriority parse(String value) {
    for (final priority in values) {
      if (priority.key == value) return priority;
    }
    throw FormatException('Priorité d’incident inconnue : $value');
  }
}

enum IncidentCondition(
  final String key,
  final String label,
  final PlancheTone tone,
) {
  neuf('new', 'Neuf', PlancheTone.ok),
  ok('ok', 'OK', PlancheTone.ok),
  damaged('damaged', 'Endommagé', PlancheTone.warning),
  missing('missing', 'Manquant', PlancheTone.danger),
  broken('broken', 'Cassé', PlancheTone.danger);

  static IncidentCondition parse(String value) {
    for (final condition in values) {
      if (condition.key == value) return condition;
    }
    throw FormatException('État d’élément inconnu : $value');
  }
}
