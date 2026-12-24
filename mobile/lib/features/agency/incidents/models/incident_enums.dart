import 'package:flutter/widgets.dart';

import '../../shared/planche/planche.dart';

enum IncidentStatus(
  final String key,
  final String label,
  final String filterLabel,
  final PlancheTone tone,
  final Color dot,
) {
  pending(
    'pending',
    'En attente',
    'En attente',
    PlancheTone.warning,
    Color(0xFF7FB8C7),
  ),
  inProgress(
    'in_progress',
    'En cours',
    'En cours',
    PlancheTone.info,
    Color(0xFF1A6F84),
  ),
  resolved('resolved', 'Résolu', 'Résolus', PlancheTone.ok, Color(0xFF1A6F84)),
  ignored(
    'ignored',
    'Ignoré',
    'Ignorés',
    PlancheTone.neutral,
    Color(0xFF7F9195),
  ),
  cancelled(
    'cancelled',
    'Annulé',
    'Annulés',
    PlancheTone.danger,
    Color(0xFFB42318),
  );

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
  final Color flag,
) {
  low('low', 'Faible', PlancheTone.neutral, Color(0xFF7F9195)),
  medium('medium', 'Moyen', PlancheTone.warning, Color(0xFF7FB8C7)),
  high('high', 'Élevé', PlancheTone.danger, Color(0xFFB42318));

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
